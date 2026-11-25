<?php

namespace App\Models;

use App\Models\Traits\BelongsToGym;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class CoachProfile extends Model
{
    use HasFactory, SoftDeletes, BelongsToGym;

    protected $fillable = [
        'user_id',
        'gym_id',
        'specialty',
        'commission_type',
        'commission_rate',
        'joined_date',
        'certifications',
    ];

    protected function casts(): array
    {
        return [
            'commission_rate' => 'decimal:2',
            'joined_date' => 'date',
            'certifications' => 'array',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}

