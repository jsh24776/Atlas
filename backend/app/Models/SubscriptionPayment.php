<?php

namespace App\Models;

use App\Models\Traits\BelongsToGym;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class SubscriptionPayment extends Model
{
    use HasFactory, BelongsToGym;

    protected $fillable = [
        'gym_id',
        'subscription_id',
        'plan_id',
        'amount',
        'payment_method',
        'payment_status',
        'reference_number',
        'bank_reference',
        'proof_path',
    ];

    protected function casts(): array
    {
        return [
            'amount' => 'decimal:2',
        ];
    }
}

