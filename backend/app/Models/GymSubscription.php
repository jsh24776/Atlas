<?php

namespace App\Models;

use App\Models\Traits\BelongsToGym;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class GymSubscription extends Model
{
    use HasFactory, BelongsToGym;

    protected $fillable = [
        'gym_id',
        'plan_id',
        'status',
        'trial_start_date',
        'trial_end_date',
        'start_date',
        'end_date',
        'next_billing_date',
    ];

    protected function casts(): array
    {
        return [
            'trial_start_date' => 'datetime',
            'trial_end_date' => 'datetime',
            'start_date' => 'datetime',
            'end_date' => 'datetime',
            'next_billing_date' => 'datetime',
        ];
    }
}

