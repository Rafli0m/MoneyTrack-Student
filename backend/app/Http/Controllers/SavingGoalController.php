<?php

namespace App\Http\Controllers;

use App\Models\SavingGoal;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SavingGoalController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $goals = SavingGoal::where('user_id', $request->user()->id)->orderBy('target_tanggal', 'asc')->get();
        return response()->json($goals);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'nama_goal' => 'required|string|max:255',
            'target_nominal' => 'required|numeric|min:0',
            'terkumpul_nominal' => 'nullable|numeric|min:0',
            'target_tanggal' => 'required|date',
            'keterangan' => 'nullable|string|max:1000',
        ]);

        if (!isset($validated['terkumpul_nominal'])) {
            $validated['terkumpul_nominal'] = 0;
        }

        $validated['status'] = $validated['terkumpul_nominal'] >= $validated['target_nominal'] ? 'achieved' : 'active';
        $validated['user_id'] = $request->user()->id;

        $goal = SavingGoal::create($validated);

        if ($validated['terkumpul_nominal'] > 0) {
            $request->user()->updateStreak();

            $category = \App\Models\Category::where(function ($query) use ($request) {
                $query->whereNull('user_id')->orWhere('user_id', $request->user()->id);
            })->where('nama_kategori', 'Menabung')->first();

            if (!$category) {
                $category = \App\Models\Category::create([
                    'user_id' => $request->user()->id,
                    'nama_kategori' => 'Menabung',
                    'icon' => 'piggy-bank',
                    'color' => '#FFD93D',
                ]);
            }

            \App\Models\Transaction::create([
                'user_id' => $request->user()->id,
                'category_id' => $category->id,
                'tanggal' => now()->format('Y-m-d'),
                'nominal' => $validated['terkumpul_nominal'],
                'tipe' => 'expense',
                'keterangan' => 'Tabungan awal target: ' . $goal->nama_goal,
            ]);
        }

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
        $validated = $request->validate([
            'nama_goal' => 'required|string|max:255',
            'target_nominal' => 'required|numeric|min:0',
            'terkumpul_nominal' => 'required|numeric|min:0',
            'target_tanggal' => 'required|date',
            'keterangan' => 'nullable|string|max:1000',
            'status' => 'nullable|in:active,achieved',
        ]);

        if (!isset($validated['status'])) {
            $validated['status'] = $validated['terkumpul_nominal'] >= $validated['target_nominal'] ? 'achieved' : 'active';
        }

        $savingGoal->update($validated);

        return response()->json($savingGoal);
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
            'nominal' => 'required|numeric|min:1',
        ]);

        $newTerkumpul = $savingGoal->terkumpul_nominal + $validated['nominal'];
        $status = $newTerkumpul >= $savingGoal->target_nominal ? 'achieved' : $savingGoal->status;

        $savingGoal->update([
            'terkumpul_nominal' => $newTerkumpul,
            'status' => $status,
        ]);

        $request->user()->updateStreak();

        $category = \App\Models\Category::where(function ($query) use ($request) {
            $query->whereNull('user_id')->orWhere('user_id', $request->user()->id);
        })->where('nama_kategori', 'Menabung')->first();

        if (!$category) {
            $category = \App\Models\Category::create([
                'user_id' => $request->user()->id,
                'nama_kategori' => 'Menabung',
                'icon' => 'piggy-bank',
                'color' => '#FFD93D',
            ]);
        }

        \App\Models\Transaction::create([
            'user_id' => $request->user()->id,
            'category_id' => $category->id,
            'tanggal' => now()->format('Y-m-d'),
            'nominal' => $validated['nominal'],
            'tipe' => 'expense',
            'keterangan' => 'Menabung untuk target: ' . $savingGoal->nama_goal,
        ]);

        return response()->json($savingGoal);
    }

    public function withdrawFunds(Request $request, SavingGoal $savingGoal): JsonResponse
    {
        if ($savingGoal->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }
        $validated = $request->validate([
            'nominal' => 'required|numeric|min:1',
        ]);

        $newTerkumpul = max(0, $savingGoal->terkumpul_nominal - $validated['nominal']);
        $status = $newTerkumpul >= $savingGoal->target_nominal ? 'achieved' : 'active';

        $savingGoal->update([
            'terkumpul_nominal' => $newTerkumpul,
            'status' => $status,
        ]);

        $category = \App\Models\Category::where(function ($query) use ($request) {
            $query->whereNull('user_id')->orWhere('user_id', $request->user()->id);
        })->where('nama_kategori', 'Menabung')->first();

        if (!$category) {
            $category = \App\Models\Category::create([
                'user_id' => $request->user()->id,
                'nama_kategori' => 'Menabung',
                'icon' => 'piggy-bank',
                'color' => '#FFD93D',
            ]);
        }

        \App\Models\Transaction::create([
            'user_id' => $request->user()->id,
            'category_id' => $category->id,
            'tanggal' => now()->format('Y-m-d'),
            'nominal' => $validated['nominal'],
            'tipe' => 'income',
            'keterangan' => 'Tarik tabungan dari target: ' . $savingGoal->nama_goal,
        ]);

        return response()->json($savingGoal);
    }
}
