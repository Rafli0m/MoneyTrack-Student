<?php

namespace App\Http\Controllers;

use App\Models\Transaction;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class TransactionController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'date_from' => 'nullable|date',
            'date_to' => 'nullable|date',
            'category_id' => 'nullable|integer',
            'tipe' => 'nullable|in:income,expense',
            'search' => 'nullable|string|max:100',
            'per_page' => 'nullable|integer|min:1|max:1000',
        ]);

        $query = Transaction::where('user_id', $request->user()->id)->with('category');

        // Filter by date range
        if (!empty($validated['date_from'])) {
            $query->whereDate('tanggal', '>=', $validated['date_from']);
        }
        if (!empty($validated['date_to'])) {
            $query->whereDate('tanggal', '<=', $validated['date_to']);
        }

        // Filter by category
        if (!empty($validated['category_id'])) {
            $query->where('category_id', $validated['category_id']);
        }

        // Filter by type
        if (!empty($validated['tipe'])) {
            $query->where('tipe', $validated['tipe']);
        }

        // Search by keyword with escaped LIKE wildcards
        if (isset($validated['search']) && $validated['search'] !== '') {
            $escaped = addcslashes($validated['search'], '%_\\');
            $query->where('keterangan', 'like', '%' . $escaped . '%');
        }

        $perPage = (int) ($validated['per_page'] ?? 10);

        $transactions = $query
            ->orderByDesc('tanggal')
            ->orderByDesc('created_at')
            ->paginate($perPage);

        return response()->json($transactions);
    }

    public function store(Request $request): JsonResponse
    {
        $userId = $request->user()->id;

        $validated = $request->validate([
            'category_id' => [
                'required',
                Rule::exists('categories', 'id')->where(function ($query) use ($userId) {
                    $query->whereNull('user_id')->orWhere('user_id', $userId);
                }),
            ],
            'tanggal' => 'required|date',
            'nominal' => 'required|numeric|gt:0|max:9999999999999.99',
            'tipe' => 'required|in:income,expense',
            'keterangan' => 'nullable|string|max:1000',
        ]);

        $validated['metode_input'] = 'manual';
        $validated['user_id'] = $userId;

        $transaction = Transaction::create($validated);
        $transaction->load('category');

        return response()->json($transaction, 201);
    }

    public function show(Transaction $transaction, Request $request): JsonResponse
    {
        if ($transaction->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }
        $transaction->load('category');
        return response()->json($transaction);
    }

    public function update(Request $request, Transaction $transaction): JsonResponse
    {
        $userId = $request->user()->id;

        if ($transaction->user_id !== $userId) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }
        $validated = $request->validate([
            'category_id' => [
                'required',
                Rule::exists('categories', 'id')->where(function ($query) use ($userId) {
                    $query->whereNull('user_id')->orWhere('user_id', $userId);
                }),
            ],
            'tanggal' => 'required|date',
            'nominal' => 'required|numeric|gt:0|max:9999999999999.99',
            'tipe' => 'required|in:income,expense',
            'keterangan' => 'nullable|string|max:1000',
        ]);

        $transaction->update($validated);
        $transaction->load('category');

        return response()->json($transaction);
    }

    public function destroy(Transaction $transaction, Request $request): JsonResponse
    {
        if ($transaction->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }
        $transaction->delete();
        return response()->json(['message' => 'Transaksi berhasil dihapus']);
    }
}
