<?php

namespace App\Models;

use App\Models\Traits\BelongsToGym;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Database\Eloquent\SoftDeletes;

class CoachingSession extends Model
{
    use HasFactory, SoftDeletes, BelongsToGym;

    protected $fillable = [
        'gym_id',
        'client_id',
        'coach_id',
        'workout_program_id',
        'workout_type',
        'workout_program_title',
        'date',
        'start_time',
        'duration_minutes',
        'status',
        'location',
        'notes',
        'session_value',
        'completed_at',
    ];

    protected function casts(): array
    {
        return [
            'date' => 'date',
            'duration_minutes' => 'integer',
            'session_value' => 'decimal:2',
            'completed_at' => 'datetime',
        ];
    }

    public function client(): BelongsTo
    {
        return $this->belongsTo(ClientProfile::class, 'client_id');
    }

    public function coach(): BelongsTo
    {
        return $this->belongsTo(User::class, 'coach_id');
    }

    public function workoutProgram(): BelongsTo
    {
        return $this->belongsTo(WorkoutProgram::class, 'workout_program_id');
    }

    public function exercises(): HasMany
    {
        return $this->hasMany(CoachingSessionExercise::class, 'coaching_session_id');
    }

    public function commission(): HasOne
    {
        return $this->hasOne(Commission::class, 'coaching_session_id');
    }
}

