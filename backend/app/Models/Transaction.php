<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Transaction extends Model
{
    protected $fillable = [
        'user_id',
        'category_id',
        'tanggal',
        'nominal',
        'tipe',
        'metode_input',
        'keterangan',
        'receipt_image',
        'ocr_text',
    ];

    protected $casts = [
        'tanggal' => 'date:Y-m-d',
        'nominal' => 'decimal:2',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }
}
