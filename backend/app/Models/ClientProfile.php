<?php

namespace App\Models;

use App\Models\Traits\BelongsToGym;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class ClientProfile extends Model
{
    use HasFactory, SoftDeletes, BelongsToGym;

    protected $fillable = [
        'gym_id',
        'coach_id',
        'package_id',
        'name',
        'email',
        'phone',
        'age',
        'weight_kg',
        'level',
        'goal',
        'current_workout_type',
        'restrictions',
        'is_active',
        'total_sessions_purchased',
        'remaining_sessions',
        'completed_sessions_count',
        'payment_status',
    ];

    protected function casts(): array
    {
        return [
            'age' => 'integer',
            'weight_kg' => 'decimal:2',
            'is_active' => 'boolean',
            'total_sessions_purchased' => 'integer',
            'remaining_sessions' => 'integer',
            'completed_sessions_count' => 'integer',
        ];
    }

    public function coach(): BelongsTo
    {
        return $this->belongsTo(User::class, 'coach_id');
    }

    public function package(): BelongsTo
    {
        return $this->belongsTo(Package::class, 'package_id');
    }

    public function weightLogs(): HasMany
    {
        return $this->hasMany(WeightLog::class, 'client_id')->orderBy('date', 'desc');
    }

    public function coachingSessions(): HasMany
    {
        return $this->hasMany(CoachingSession::class, 'client_id');
    }

    public function payments(): HasMany
    {
        return $this->hasMany(Payment::class, 'client_id')->orderBy('date', 'desc');
    }

    public function clientPackages(): HasMany
    {
        return $this->hasMany(ClientPackage::class, 'client_id');
    }
}

