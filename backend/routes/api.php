<?php

use App\Http\Controllers\AuthController;
use App\Http\Controllers\CategoryController;
use App\Http\Controllers\DashboardController;
use App\Http\Controllers\ProfileController;
use App\Http\Controllers\TransactionController;
use App\Http\Controllers\SavingGoalController;
use Illuminate\Support\Facades\Route;

// Public routes (rate-limited against brute-force & spam)
Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:login');
Route::post('/register', [AuthController::class, 'register'])->middleware('throttle:10,1');

// Protected routes
Route::middleware(['auth:sanctum', 'throttle:120,1'])->group(function () {
    // Auth
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/user', [AuthController::class, 'user']);

    // Dashboard
    Route::get('/dashboard', [DashboardController::class, 'index']);

    // Transactions
    Route::apiResource('transactions', TransactionController::class);

    // Categories
    Route::apiResource('categories', CategoryController::class);

    // Saving Goals
    Route::apiResource('saving-goals', SavingGoalController::class);
    Route::post('saving-goals/{saving_goal}/add-funds', [SavingGoalController::class, 'addFunds']);
    Route::post('saving-goals/{saving_goal}/withdraw-funds', [SavingGoalController::class, 'withdrawFunds']);

    // Settings
    Route::get('/settings', [ProfileController::class, 'getSettings']);
    Route::put('/settings', [ProfileController::class, 'updateSettings']);

    // Profile
    Route::put('/profile', [ProfileController::class, 'updateProfile']);
    Route::put('/profile/password', [ProfileController::class, 'changePassword'])->middleware('throttle:10,1');
});
