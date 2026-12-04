<?php

namespace App\Http\Controllers;

use App\Models\Setting;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;

class ProfileController extends Controller
{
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
            'monthly_budget' => 'nullable|numeric|min:0',
        ]);

        $setting = Setting::query()->whereUserId($request->user()->id)->first();
        if (!$setting) {
            $validated['user_id'] = $request->user()->id;
            $setting = Setting::create($validated);
        } else {
            $setting->update($validated);
        }

        return response()->json($setting);
    }

    public function updateProfile(Request $request): JsonResponse
    {
        $user = $request->user();

        try {
            $validated = $request->validate([
                'name' => 'required|string|max:255',
                'email' => 'required|email|unique:users,email,' . $user->id,
                'avatar' => 'nullable|image|mimes:jpeg,png,jpg,gif|max:2048',
            ]);
        } catch (\Illuminate\Validation\ValidationException $e) {
            \Illuminate\Support\Facades\Log::error('Profile validation failed: ' . json_encode($e->errors()));
            \Illuminate\Support\Facades\Log::error('Request data: ' . json_encode($request->all()));
            \Illuminate\Support\Facades\Log::error('Request files: ' . json_encode($_FILES));
            throw $e;
        }

        if ($request->hasFile('avatar')) {
            if ($user->avatar) {
                Storage::disk('public')->delete($user->avatar);
            }
            $path = $request->file('avatar')->store('avatars', 'public');
            $validated['avatar'] = $path;
        } else {
            unset($validated['avatar']);
        }

        $user->update($validated);

        return response()->json($user);
    }

    public function changePassword(Request $request): JsonResponse
    {
        $request->validate([
            'current_password' => 'required',
            'password' => 'required|min:6|confirmed',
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

        return response()->json(['message' => 'Password berhasil diubah']);
    }
}
