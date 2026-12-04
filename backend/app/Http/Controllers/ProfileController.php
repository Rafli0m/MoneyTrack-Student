<?php

namespace App\Http\Controllers;

use App\Models\Setting;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class ProfileController extends Controller
{
    private function storeSanitizedAvatar(UploadedFile $file): string
    {
        // Re-encode via GD when available to strip all EXIF metadata (GPS/device info) and polyglots
        if (extension_loaded('gd')) {
            $raw = file_get_contents($file->getRealPath());
            $src = $raw !== false ? @imagecreatefromstring($raw) : false;

            if ($src !== false) {
                $width = imagesx($src);
                $height = imagesy($src);
                $maxDim = 512;

                if ($width > $maxDim || $height > $maxDim) {
                    $scale = min($maxDim / $width, $maxDim / $height);
                    $newW = max(1, (int) round($width * $scale));
                    $newH = max(1, (int) round($height * $scale));
                    $dst = imagecreatetruecolor($newW, $newH);
                    $white = imagecolorallocate($dst, 255, 255, 255);
                    imagefill($dst, 0, 0, $white);
                    imagecopyresampled($dst, $src, 0, 0, 0, 0, $newW, $newH, $width, $height);
                    imagedestroy($src);
                    $src = $dst;
                }

                ob_start();
                imagejpeg($src, null, 85);
                $encoded = ob_get_clean();
                imagedestroy($src);

                if ($encoded !== false && strlen($encoded) > 0) {
                    $path = 'avatars/' . Str::uuid()->toString() . '.jpg';
                    Storage::disk('public')->put($path, $encoded);
                    return $path;
                }
            }
        }

        return $file->store('avatars', 'public');
    }

    public function getSettings(Request $request): JsonResponse
    {
        $setting = Setting::query()->whereUserId($request->user()->id)->first();
        if (!$setting) {
            $setting = Setting::create([
                'user_id' => $request->user()->id,
                'parent_name' => 'Orang Tua',
                'parent_phone' => '',
                'parent_email' => '',
                'monthly_budget' => 2000000,
            ]);
        }
        return response()->json($setting);
    }

    public function updateSettings(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'parent_name' => 'nullable|string|max:255',
            'parent_phone' => 'nullable|string|max:50',
            'parent_email' => 'nullable|email|max:255',
            'monthly_budget' => 'nullable|numeric|min:0|max:9999999999999.99',
        ]);

        if (array_key_exists('monthly_budget', $validated) && $validated['monthly_budget'] === null) {
            $validated['monthly_budget'] = 0;
        }

        $setting = Setting::query()->whereUserId($request->user()->id)->first();
        if (!$setting) {
            $validated['user_id'] = $request->user()->id;
            $validated['monthly_budget'] = $validated['monthly_budget'] ?? 0;
            $setting = Setting::create($validated);
        } else {
            $setting->update($validated);
        }

        return response()->json($setting);
    }

    public function updateProfile(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|email|unique:users,email,' . $user->id,
            'avatar' => 'nullable|image|mimes:jpeg,png,jpg,gif|max:2048|dimensions:max_width=2048,max_height=2048',
        ]);

        $user->name = $validated['name'];
        $user->email = $validated['email'];

        if ($request->hasFile('avatar')) {
            if ($user->avatar) {
                Storage::disk('public')->delete($user->avatar);
            }
            $user->avatar = $this->storeSanitizedAvatar($request->file('avatar'));
        }

        $user->save();

        return response()->json($user);
    }

    public function changePassword(Request $request): JsonResponse
    {
        $request->validate([
            'current_password' => 'required|string|max:72',
            'password' => 'required|string|min:6|max:72|confirmed',
        ]);

        $user = $request->user();

        if (!Hash::check($request->current_password, $user->password)) {
            throw ValidationException::withMessages([
                'current_password' => ['Password saat ini salah.'],
            ]);
        }

        $user->update([
            'password' => Hash::make($request->password),
        ]);

        // Revoke all other tokens on password change for security
        $currentTokenId = $user->currentAccessToken()?->id;
        if ($currentTokenId) {
            $user->tokens()->where('id', '!=', $currentTokenId)->delete();
        }

        return response()->json(['message' => 'Password berhasil diubah']);
    }
}
