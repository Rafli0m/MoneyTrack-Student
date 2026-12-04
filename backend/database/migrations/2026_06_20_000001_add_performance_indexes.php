<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('transactions', function (Blueprint $table) {
            $table->index(['user_id', 'tanggal'], 'idx_transactions_user_tanggal');
            $table->index(['user_id', 'tipe', 'tanggal'], 'idx_transactions_user_tipe_tanggal');
        });

        Schema::table('saving_goals', function (Blueprint $table) {
            $table->index(['user_id', 'target_tanggal'], 'idx_saving_goals_user_target_tanggal');
        });

        // Deduplicate settings per user_id (keep latest row) before adding UNIQUE constraint
        $duplicateUserIds = DB::table('settings')
            ->select('user_id')
            ->groupBy('user_id')
            ->havingRaw('COUNT(*) > 1')
            ->pluck('user_id');

        foreach ($duplicateUserIds as $userId) {
            $keepId = DB::table('settings')->where('user_id', $userId)->max('id');
            DB::table('settings')->where('user_id', $userId)->where('id', '!=', $keepId)->delete();
        }

        Schema::table('settings', function (Blueprint $table) {
            $table->unique('user_id', 'uniq_settings_user_id');
        });
    }

    public function down(): void
    {
        Schema::table('transactions', function (Blueprint $table) {
            $table->dropIndex('idx_transactions_user_tanggal');
            $table->dropIndex('idx_transactions_user_tipe_tanggal');
        });

        Schema::table('saving_goals', function (Blueprint $table) {
            $table->dropIndex('idx_saving_goals_user_target_tanggal');
        });

        Schema::table('settings', function (Blueprint $table) {
            $table->dropUnique('uniq_settings_user_id');
        });
    }
};
