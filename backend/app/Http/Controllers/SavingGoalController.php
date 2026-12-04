<?php

namespace App\Http\Controllers;

use App\Models\Category;
use App\Models\SavingGoal;
use App\Models\Transaction;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class SavingGoalController extends Controller
{
    private function findOrCreateSavingCategory(int $userId): Category
    {
        $category = Category::where(function ($query) use ($userId) {
            $query->whereNull('user_id')->orWhere('user_id', $userId);
        })->where('nama_kategori', 'Menabung')->first();

        if (!$category) {
            $category = Category::create([
                'user_id' => $userId,
                'nama_kategori' => 'Menabung',
                'icon' => 'piggy-bank',
                'color' => '#FFD93D',
            ]);
        }

        return $category;
    }

    public function index(Request $request): JsonResponse
    {
        $goals = SavingGoal::where('user_id', $request->user()->id)->orderBy('target_tanggal', 'asc')->get();
        return response()->json($goals);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'nama_goal' => 'required|string|max:255',
            'target_nominal' => 'required|numeric|min:1|max:9999999999999.99',
            'terkumpul_nominal' => 'nullable|numeric|min:0|max:9999999999999.99',
            'target_tanggal' => 'required|date',
            'keterangan' => 'nullable|string|max:1000',
        ]);

        $validated['terkumpul_nominal'] = $validated['terkumpul_nominal'] ?? 0;
        $validated['status'] = (float) $validated['terkumpul_nominal'] >= (float) $validated['target_nominal'] ? 'achieved' : 'active';
        $validated['user_id'] = $request->user()->id;

        $goal = DB::transaction(function () use ($validated, $request) {
            $goal = SavingGoal::create($validated);

            if ((float) $validated['terkumpul_nominal'] > 0) {
                $request->user()->updateStreak();
                $category = $this->findOrCreateSavingCategory($request->user()->id);

                Transaction::create([
                    'user_id' => $request->user()->id,
                    'category_id' => $category->id,
                    'tanggal' => now()->format('Y-m-d'),
                    'nominal' => $validated['terkumpul_nominal'],
                    'tipe' => 'expense',
                    'keterangan' => 'Tabungan awal target: ' . $goal->nama_goal,
                ]);
            }

            return $goal;
        });

        return response()->json($goal, 201);
    }

    public function show(SavingGoal $savingGoal, Request $request): JsonResponse
    {
        if ($savingGoal->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }
        return response()->json($savingGoal);
    }

    public function update(Request $request, SavingGoal $savingGoal): JsonResponse
    {
        if ($savingGoal->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }

        // Only metadata is editable via PUT; terkumpul_nominal & status are exclusively
        // managed server-side through addFunds/withdrawFunds to preserve ledger integrity.
        $validated = $request->validate([
            'nama_goal' => 'required|string|max:255',
            'target_nominal' => 'required|numeric|min:1|max:9999999999999.99',
            'target_tanggal' => 'required|date',
            'keterangan' => 'nullable|string|max:1000',
        ]);

        $updatedGoal = DB::transaction(function () use ($savingGoal, $validated) {
            $lockedGoal = SavingGoal::whereKey($savingGoal->id)->lockForUpdate()->firstOrFail();
            $status = (float) $lockedGoal->terkumpul_nominal >= (float) $validated['target_nominal']
                ? 'achieved'
                : 'active';

            $lockedGoal->update([
                ...$validated,
                'status' => $status,
            ]);

            return $lockedGoal->fresh();
        });

        return response()->json($updatedGoal);
    }

    public function destroy(SavingGoal $savingGoal, Request $request): JsonResponse
    {
        if ($savingGoal->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }
        $savingGoal->delete();
        return response()->json(['message' => 'Target tabungan berhasil dihapus']);
    }

    public function addFunds(Request $request, SavingGoal $savingGoal): JsonResponse
    {
        if ($savingGoal->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }
        $validated = $request->validate([
            'nominal' => 'required|numeric|min:1|max:9999999999999.99',
        ]);

        $updatedGoal = DB::transaction(function () use ($savingGoal, $validated, $request) {
            $lockedGoal = SavingGoal::whereKey($savingGoal->id)->lockForUpdate()->firstOrFail();

            if ($lockedGoal->status === 'achieved') {
                throw ValidationException::withMessages([
                    'nominal' => ['Target tabungan ini sudah tercapai.'],
                ]);
            }

            $newTerkumpul = (float) $lockedGoal->terkumpul_nominal + (float) $validated['nominal'];
            $status = $newTerkumpul >= (float) $lockedGoal->target_nominal ? 'achieved' : 'active';

            $lockedGoal->update([
                'terkumpul_nominal' => $newTerkumpul,
                'status' => $status,
            ]);

            $request->user()->updateStreak();
            $category = $this->findOrCreateSavingCategory($request->user()->id);

            Transaction::create([
                'user_id' => $request->user()->id,
                'category_id' => $category->id,
                'tanggal' => now()->format('Y-m-d'),
                'nominal' => $validated['nominal'],
                'tipe' => 'expense',
                'keterangan' => 'Menabung untuk target: ' . $lockedGoal->nama_goal,
            ]);

            return $lockedGoal->fresh();
        });

        return response()->json($updatedGoal);
    }

    public function withdrawFunds(Request $request, SavingGoal $savingGoal): JsonResponse
    {
        if ($savingGoal->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }
        $validated = $request->validate([
            'nominal' => 'required|numeric|min:1|max:9999999999999.99',
        ]);

        $updatedGoal = DB::transaction(function () use ($savingGoal, $validated, $request) {
            $lockedGoal = SavingGoal::whereKey($savingGoal->id)->lockForUpdate()->firstOrFail();
            $available = (float) $lockedGoal->terkumpul_nominal;
            $amount = (float) $validated['nominal'];

            if ($amount > $available) {
                throw ValidationException::withMessages([
                    'nominal' => ['Nominal penarikan melebihi dana terkumpul.'],
                ]);
            }

            $newTerkumpul = round($available - $amount, 2);
            $status = $newTerkumpul >= (float) $lockedGoal->target_nominal ? 'achieved' : 'active';

            $lockedGoal->update([
                'terkumpul_nominal' => $newTerkumpul,
                'status' => $status,
            ]);

            $category = $this->findOrCreateSavingCategory($request->user()->id);

            Transaction::create([
                'user_id' => $request->user()->id,
                'category_id' => $category->id,
                'tanggal' => now()->format('Y-m-d'),
                'nominal' => $amount,
                'tipe' => 'income',
                'keterangan' => 'Tarik tabungan dari target: ' . $lockedGoal->nama_goal,
            ]);

            return $lockedGoal->fresh();
        });

        return response()->json($updatedGoal);
    }
}
