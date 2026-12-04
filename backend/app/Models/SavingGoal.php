<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SavingGoal extends Model
{
    protected $fillable = [
        'user_id',
        'nama_goal',
        'target_nominal',
        'terkumpul_nominal',
        'target_tanggal',
        'keterangan',
        'status',
    ];

    protected $casts = [
        'target_nominal' => 'decimal:2',
        'terkumpul_nominal' => 'decimal:2',
        'target_tanggal' => 'date',
    ];
}
