<?php

namespace App\Http\Controllers;

use App\Models\Transaction;
use App\Models\Setting;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class DashboardController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $trendType = $request->query('trend', 'daily');

        // Calculate date range based on trend
        if ($trendType === 'weekly') {
            $startDate = Carbon::now()->subWeeks(3)->startOfWeek()->format('Y-m-d 00:00:00');
            $endDate = Carbon::now()->endOfWeek()->format('Y-m-d 23:59:59');
        } elseif ($trendType === 'monthly') {
            $startDate = Carbon::now()->subMonths(5)->startOfMonth()->format('Y-m-d 00:00:00');
            $endDate = Carbon::now()->endOfMonth()->format('Y-m-d 23:59:59');
        } else { // daily
            $startDate = Carbon::now()->subDays(6)->format('Y-m-d 00:00:00');
            $endDate = Carbon::now()->format('Y-m-d 23:59:59');
        }

        // Total income and expense for the trend period
        $totalIncome = Transaction::query()->where(['user_id' => $userId, 'tipe' => 'income'])
            ->whereBetween('tanggal', [$startDate, $endDate])
            ->sum('nominal');
        $totalExpense = Transaction::query()->where(['user_id' => $userId, 'tipe' => 'expense'])
            ->whereBetween('tanggal', [$startDate, $endDate])
            ->sum('nominal');
        $balance = $totalIncome - $totalExpense;
        $transactionCount = Transaction::query()->where(['user_id' => $userId])
            ->whereBetween('tanggal', [$startDate, $endDate])
            ->count();

        // Last 7 days spending trend or weekly or monthly
        $trend = [];
        if ($trendType === 'weekly') {
            for ($i = 3; $i >= 0; $i--) {
                $startOfWeek = Carbon::now()->subWeeks($i)->startOfWeek()->format('Y-m-d');
                $endOfWeek = Carbon::now()->subWeeks($i)->endOfWeek()->format('Y-m-d');
                $weekExpense = Transaction::query()->where(['user_id' => $userId, 'tipe' => 'expense'])
                    ->whereBetween('tanggal', [$startOfWeek, $endOfWeek])
                    ->sum('nominal');
                $weekIncome = Transaction::query()->where(['user_id' => $userId, 'tipe' => 'income'])
                    ->whereBetween('tanggal', [$startOfWeek, $endOfWeek])
                    ->sum('nominal');
                $trend[] = [
                    'date' => 'Minggu ' . (4 - $i),
                    'expense' => (float) $weekExpense,
                    'income' => (float) $weekIncome,
                ];
            }
        } elseif ($trendType === 'monthly') {
            for ($i = 5; $i >= 0; $i--) {
                $monthStart = Carbon::now()->subMonths($i)->startOfMonth()->format('Y-m-d');
                $monthEnd = Carbon::now()->subMonths($i)->endOfMonth()->format('Y-m-d');
                $monthExpense = Transaction::query()->where(['user_id' => $userId, 'tipe' => 'expense'])
                    ->whereBetween('tanggal', [$monthStart, $monthEnd])
                    ->sum('nominal');
                $monthIncome = Transaction::query()->where(['user_id' => $userId, 'tipe' => 'income'])
                    ->whereBetween('tanggal', [$monthStart, $monthEnd])
                    ->sum('nominal');
                $trend[] = [
                    'date' => Carbon::now()->subMonths($i)->translatedFormat('F'),
                    'expense' => (float) $monthExpense,
                    'income' => (float) $monthIncome,
                ];
            }
        } else {
            for ($i = 6; $i >= 0; $i--) {
                $date = Carbon::now()->subDays($i)->format('Y-m-d');
                $dayExpense = Transaction::query()->where(['user_id' => $userId, 'tipe' => 'expense'])
                    ->whereDate('tanggal', $date)
                    ->sum('nominal');
                $dayIncome = Transaction::query()->where(['user_id' => $userId, 'tipe' => 'income'])
                    ->whereDate('tanggal', $date)
                    ->sum('nominal');
                $trend[] = [
                    'date' => Carbon::parse($date)->translatedFormat('D'),
                    'expense' => (float) $dayExpense,
                    'income' => (float) $dayIncome,
                ];
            }
        }

        // Category breakdown (expense) for the trend period
        $categoryBreakdown = Transaction::query()->where(['transactions.user_id' => $userId, 'tipe' => 'expense'])
            ->whereBetween('transactions.tanggal', [$startDate, $endDate])
            ->selectRaw('categories.nama_kategori as category, categories.color, SUM(transactions.nominal) as total')
            ->join('categories', DB::raw('transactions.category_id'), '=', DB::raw('categories.id'))
            ->groupBy('categories.id', 'categories.nama_kategori', 'categories.color')
            ->orderBy(DB::raw('total'), 'desc')
            ->get()
            ->map(fn($row) => [
                'category' => $row->category,
                'color' => $row->color,
                'total' => (float) $row->total,
            ]);

        // Recent 5 transactions
        $recentTransactions = Transaction::query()->where(['user_id' => $userId])
            ->with('category')
            ->orderBy(DB::raw('tanggal'), 'desc')
            ->orderBy(DB::raw('created_at'), 'desc')
            ->take(5)
            ->get()
            ->map(fn($t) => [
                'id' => $t->id,
                'tanggal' => $t->tanggal->format('Y-m-d'),
                'nominal' => (float) $t->nominal,
                'tipe' => $t->tipe,
                'keterangan' => $t->keterangan,
                'category' => $t->category ? [
                    'id' => $t->category->id,
                    'nama_kategori' => $t->category->nama_kategori,
                    'color' => $t->category->color,
                    'icon' => $t->category->icon,
                ] : null,
            ]);

        // Fetch monthly budget
        $setting = Setting::query()->where(['user_id' => $userId])->first();
        $monthlyBudget = $setting ? (float) $setting->monthly_budget : 0;

        // Calculate trends vs last month
        $currentMonthStart = Carbon::now()->startOfMonth()->format('Y-m-d 00:00:00');
        $currentMonthEnd = Carbon::now()->endOfMonth()->format('Y-m-d 23:59:59');
        $lastMonthStart = Carbon::now()->subMonth()->startOfMonth()->format('Y-m-d 00:00:00');
        $lastMonthEnd = Carbon::now()->subMonth()->endOfMonth()->format('Y-m-d 23:59:59');

        $currentMonthIncome = Transaction::query()->where(['user_id' => $userId, 'tipe' => 'income'])
            ->whereBetween('tanggal', [$currentMonthStart, $currentMonthEnd])
            ->sum('nominal');

        $lastMonthIncome = Transaction::query()->where(['user_id' => $userId, 'tipe' => 'income'])
            ->whereBetween('tanggal', [$lastMonthStart, $lastMonthEnd])
            ->sum('nominal');

        $currentMonthExpense = Transaction::query()->where(['user_id' => $userId, 'tipe' => 'expense'])
            ->whereBetween('tanggal', [$currentMonthStart, $currentMonthEnd])
            ->sum('nominal');

        $lastMonthExpense = Transaction::query()->where(['user_id' => $userId, 'tipe' => 'expense'])
            ->whereBetween('tanggal', [$lastMonthStart, $lastMonthEnd])
            ->sum('nominal');

        if ($lastMonthIncome == 0) {
            $incomeTrend = $currentMonthIncome > 0 ? 100.0 : 0.0;
        } else {
            $incomeTrend = (($currentMonthIncome - $lastMonthIncome) / $lastMonthIncome) * 100;
        }

        if ($lastMonthExpense == 0) {
            $expenseTrend = $currentMonthExpense > 0 ? 100.0 : 0.0;
        } else {
            $expenseTrend = (($currentMonthExpense - $lastMonthExpense) / $lastMonthExpense) * 100;
        }

        $incomeTrend = round($incomeTrend, 1);
        $expenseTrend = round($expenseTrend, 1);

        $currentMonthBalance = $currentMonthIncome - $currentMonthExpense;
        $currentMonthTransactionCount = Transaction::query()->where(['user_id' => $userId])
            ->whereBetween('tanggal', [$currentMonthStart, $currentMonthEnd])
            ->count();
        $currentMonthCategoryBreakdown = Transaction::query()->where(['transactions.user_id' => $userId, 'tipe' => 'expense'])
            ->whereBetween('transactions.tanggal', [$currentMonthStart, $currentMonthEnd])
            ->selectRaw('categories.nama_kategori as category, categories.color, SUM(transactions.nominal) as total')
            ->join('categories', DB::raw('transactions.category_id'), '=', DB::raw('categories.id'))
            ->groupBy('categories.id', 'categories.nama_kategori', 'categories.color')
            ->orderBy(DB::raw('total'), 'desc')
            ->get()
            ->map(fn($row) => [
                'category' => $row->category,
                'color' => $row->color,
                'total' => (float) $row->total,
            ]);

        $allTimeIncome = Transaction::query()->where(['user_id' => $userId, 'tipe' => 'income'])->sum('nominal');
        $allTimeExpense = Transaction::query()->where(['user_id' => $userId, 'tipe' => 'expense'])->sum('nominal');
        $allTimeBalance = $allTimeIncome - $allTimeExpense;

        return response()->json([
            'total_income' => (float) $totalIncome,
            'total_expense' => (float) $totalExpense,
            'balance' => (float) $balance,
            'transaction_count' => $transactionCount,
            'spending_trend' => $trend,
            'category_breakdown' => $categoryBreakdown,
            'recent_transactions' => $recentTransactions,
            'monthly_budget' => $monthlyBudget,
            'income_trend' => (float) $incomeTrend,
            'expense_trend' => (float) $expenseTrend,
            'current_month_income' => (float) $currentMonthIncome,
            'current_month_expense' => (float) $currentMonthExpense,
            'current_month_balance' => (float) $currentMonthBalance,
            'all_time_balance' => (float) $allTimeBalance,
            'current_month_transaction_count' => $currentMonthTransactionCount,
            'current_month_category_breakdown' => $currentMonthCategoryBreakdown,
        ]);
    }
}
