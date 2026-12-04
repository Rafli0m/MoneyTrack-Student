<?php

namespace App\Http\Controllers;

use App\Models\Setting;
use App\Models\Transaction;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Collection;

class DashboardController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $trendType = $request->query('trend', 'daily');
        $now = Carbon::now();

        // Calculate date range based on trend
        if ($trendType === 'weekly') {
            $startDate = $now->copy()->subWeeks(3)->startOfWeek()->format('Y-m-d');
            $endDate = $now->copy()->endOfWeek()->format('Y-m-d');
        } elseif ($trendType === 'monthly') {
            $startDate = $now->copy()->startOfMonth()->subMonths(5)->format('Y-m-d');
            $endDate = $now->copy()->endOfMonth()->format('Y-m-d');
        } else { // daily
            $startDate = $now->copy()->subDays(6)->format('Y-m-d');
            $endDate = $now->copy()->format('Y-m-d');
        }

        // Current & previous month ranges (anchored to startOfMonth to prevent 29-31st overflow)
        $currentMonthRef = $now->copy()->startOfMonth();
        $lastMonthRef = $currentMonthRef->copy()->subMonth();
        $currentMonthStart = $currentMonthRef->format('Y-m-d');
        $currentMonthEnd = $currentMonthRef->copy()->endOfMonth()->format('Y-m-d');
        $lastMonthStart = $lastMonthRef->format('Y-m-d');
        $lastMonthEnd = $lastMonthRef->copy()->endOfMonth()->format('Y-m-d');

        // Single query covering both the requested trend window AND current/last month
        $overallStart = min($startDate, $lastMonthStart);
        $overallEnd = max($endDate, $currentMonthEnd);

        $dailyStats = Transaction::query()
            ->where('user_id', $userId)
            ->whereDate('tanggal', '>=', $overallStart)
            ->whereDate('tanggal', '<=', $overallEnd)
            ->selectRaw('DATE(tanggal) as tx_date, tipe, SUM(nominal) as total, COUNT(*) as cnt')
            ->groupByRaw('DATE(tanggal), tipe')
            ->get();

        // Helper to aggregate dailyStats in memory for any [from, to] Y-m-d range
        $sumRange = static function (Collection $rows, string $from, string $to): array {
            $income = 0.0;
            $expense = 0.0;
            $count = 0;

            foreach ($rows as $row) {
                if ($row->tx_date >= $from && $row->tx_date <= $to) {
                    $count += (int) $row->cnt;
                    if ($row->tipe === 'income') {
                        $income += (float) $row->total;
                    } elseif ($row->tipe === 'expense') {
                        $expense += (float) $row->total;
                    }
                }
            }

            return ['income' => $income, 'expense' => $expense, 'count' => $count];
        };

        // Period summary totals
        $periodTotals = $sumRange($dailyStats, $startDate, $endDate);
        $totalIncome = $periodTotals['income'];
        $totalExpense = $periodTotals['expense'];
        $balance = $totalIncome - $totalExpense;
        $transactionCount = $periodTotals['count'];

        // Build trend buckets in memory (0 extra SQL queries)
        $trend = [];
        if ($trendType === 'weekly') {
            for ($i = 3; $i >= 0; $i--) {
                $weekRef = $now->copy()->subWeeks($i);
                $bucket = $sumRange(
                    $dailyStats,
                    $weekRef->copy()->startOfWeek()->format('Y-m-d'),
                    $weekRef->copy()->endOfWeek()->format('Y-m-d')
                );
                $trend[] = [
                    'date' => 'Minggu ' . (4 - $i),
                    'expense' => $bucket['expense'],
                    'income' => $bucket['income'],
                ];
            }
        } elseif ($trendType === 'monthly') {
            for ($i = 5; $i >= 0; $i--) {
                $monthRef = $now->copy()->startOfMonth()->subMonths($i);
                $bucket = $sumRange(
                    $dailyStats,
                    $monthRef->format('Y-m-d'),
                    $monthRef->copy()->endOfMonth()->format('Y-m-d')
                );
                $trend[] = [
                    'date' => $monthRef->translatedFormat('F'),
                    'expense' => $bucket['expense'],
                    'income' => $bucket['income'],
                ];
            }
        } else {
            for ($i = 6; $i >= 0; $i--) {
                $dateRef = $now->copy()->subDays($i);
                $date = $dateRef->format('Y-m-d');
                $bucket = $sumRange($dailyStats, $date, $date);
                $trend[] = [
                    'date' => $dateRef->translatedFormat('D'),
                    'expense' => $bucket['expense'],
                    'income' => $bucket['income'],
                ];
            }
        }

        // Current & last month stats (computed in memory from dailyStats)
        $currentMonthTotals = $sumRange($dailyStats, $currentMonthStart, $currentMonthEnd);
        $lastMonthTotals = $sumRange($dailyStats, $lastMonthStart, $lastMonthEnd);

        $currentMonthIncome = $currentMonthTotals['income'];
        $currentMonthExpense = $currentMonthTotals['expense'];
        $currentMonthBalance = $currentMonthIncome - $currentMonthExpense;
        $currentMonthTransactionCount = $currentMonthTotals['count'];
        $lastMonthIncome = $lastMonthTotals['income'];
        $lastMonthExpense = $lastMonthTotals['expense'];

        $incomeTrend = $lastMonthIncome == 0
            ? ($currentMonthIncome > 0 ? 100.0 : 0.0)
            : (($currentMonthIncome - $lastMonthIncome) / $lastMonthIncome) * 100;

        $expenseTrend = $lastMonthExpense == 0
            ? ($currentMonthExpense > 0 ? 100.0 : 0.0)
            : (($currentMonthExpense - $lastMonthExpense) / $lastMonthExpense) * 100;

        $incomeTrend = round($incomeTrend, 1);
        $expenseTrend = round($expenseTrend, 1);

        // Category breakdown (expense) for trend period
        $categoryBreakdown = $this->getExpenseCategoryBreakdown($userId, $startDate, $endDate);

        // Current-month category breakdown (reuse if ranges match)
        $currentMonthCategoryBreakdown = ($startDate === $currentMonthStart && $endDate === $currentMonthEnd)
            ? $categoryBreakdown
            : $this->getExpenseCategoryBreakdown($userId, $currentMonthStart, $currentMonthEnd);

        // Recent 5 transactions
        $recentTransactions = Transaction::query()
            ->where('user_id', $userId)
            ->with('category')
            ->orderByDesc('tanggal')
            ->orderByDesc('created_at')
            ->take(5)
            ->get()
            ->map(fn ($t) => [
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
        $setting = Setting::query()->where('user_id', $userId)->first();
        $monthlyBudget = $setting ? (float) $setting->monthly_budget : 0.0;

        // Single query for all-time income & expense totals
        $allTimeRows = Transaction::query()
            ->where('user_id', $userId)
            ->selectRaw('tipe, SUM(nominal) as total')
            ->groupBy('tipe')
            ->pluck('total', 'tipe');

        $allTimeBalance = (float) ($allTimeRows['income'] ?? 0) - (float) ($allTimeRows['expense'] ?? 0);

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

    private function getExpenseCategoryBreakdown(int $userId, string $startDate, string $endDate): Collection
    {
        return Transaction::query()
            ->where('transactions.user_id', $userId)
            ->where('transactions.tipe', 'expense')
            ->whereDate('transactions.tanggal', '>=', $startDate)
            ->whereDate('transactions.tanggal', '<=', $endDate)
            ->selectRaw('categories.nama_kategori as category, categories.color, SUM(transactions.nominal) as total')
            ->join('categories', 'transactions.category_id', '=', 'categories.id')
            ->groupBy('categories.id', 'categories.nama_kategori', 'categories.color')
            ->orderByDesc('total')
            ->get()
            ->map(fn ($row) => [
                'category' => $row->category,
                'color' => $row->color,
                'total' => (float) $row->total,
            ]);
    }
}
