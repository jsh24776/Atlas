<?php

namespace App\Models;

use App\Models\Traits\BelongsToGym;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class ClientPackage extends Model
{
    use HasFactory, SoftDeletes, BelongsToGym;

    protected $fillable = [
        'gym_id',
        'client_id',
        'package_id',
        'coach_id',
        'total_sessions',
        'remaining_sessions',
        'purchase_price',
        'purchase_date',
        'expiration_date',
        'payment_status',
        'status',
    ];

    protected function casts(): array
    {
        return [
            'total_sessions' => 'integer',
            'remaining_sessions' => 'integer',
            'purchase_price' => 'decimal:2',
            'purchase_date' => 'date',
            'expiration_date' => 'date',
        ];
    }

    public function client(): BelongsTo
    {
        return $this->belongsTo(ClientProfile::class, 'client_id');
    }

    public function package(): BelongsTo
    {
        return $this->belongsTo(Package::class, 'package_id');
    }

    public function coach(): BelongsTo
    {
        return $this->belongsTo(User::class, 'coach_id');
    }
}

