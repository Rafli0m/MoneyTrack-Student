<?php

namespace App\Http\Controllers;

use App\Models\Category;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CategoryController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $categories = Category::whereNull('user_id')
            ->orWhere('user_id', $userId)
            ->withCount(['transactions' => function ($query) use ($userId) {
                $query->where('user_id', $userId);
            }])
            ->orderBy('nama_kategori')
            ->get()
            ->map(fn($c) => [
                'id' => $c->id,
                'user_id' => $c->user_id,
                'is_default' => $c->user_id === null,
                'nama_kategori' => $c->nama_kategori,
                'icon' => $c->icon,
                'color' => $c->color,
                'transactions_count' => $c->transactions_count,
                'created_at' => $c->created_at,
                'updated_at' => $c->updated_at,
            ]);

        return response()->json($categories);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'nama_kategori' => 'required|string|max:255',
            'icon' => 'nullable|string|max:255',
            'color' => ['nullable', 'string', 'regex:/^#[0-9A-Fa-f]{6}$/'],
        ]);
        $validated['user_id'] = $request->user()->id;
        $validated['color'] = $validated['color'] ?? '#6366f1';

        $category = Category::create($validated);

        return response()->json($category, 201);
    }

    public function show(Category $category, Request $request): JsonResponse
    {
        if ($category->user_id !== null && $category->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }
        $category->loadCount(['transactions' => function ($query) use ($request) {
            $query->where('user_id', $request->user()->id);
        }]);
        return response()->json($category);
    }

    public function update(Request $request, Category $category): JsonResponse
    {
        if ($category->user_id === null) {
            return response()->json(['message' => 'Default categories cannot be updated.'], 403);
        }
        if ($category->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }
        $validated = $request->validate([
            'nama_kategori' => 'required|string|max:255',
            'icon' => 'nullable|string|max:255',
            'color' => ['nullable', 'string', 'regex:/^#[0-9A-Fa-f]{6}$/'],
        ]);
        if (array_key_exists('color', $validated) && $validated['color'] === null) {
            unset($validated['color']);
        }

        $category->update($validated);
        return response()->json($category);
    }

    public function destroy(Category $category, Request $request): JsonResponse
    {
        if ($category->user_id === null) {
            return response()->json(['message' => 'Default categories cannot be deleted.'], 403);
        }
        if ($category->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }
        if ($category->transactions()->where('user_id', $request->user()->id)->count() > 0) {
            return response()->json([
                'message' => 'Kategori tidak dapat dihapus karena memiliki transaksi.',
            ], 422);
        }

        $category->delete();

        return response()->json(['message' => 'Kategori berhasil dihapus']);
    }
}
