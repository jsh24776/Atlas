<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class CoachingSessionExercise extends Model
{
    use HasFactory;

    protected $fillable = [
        'coaching_session_id',
        'name',
        'muscle_group',
        'target_sets',
        'target_reps',
        'target_weight_kg',
        'rest_seconds',
        'completed_sets',
    ];

    protected function casts(): array
    {
        return [
            'target_sets' => 'integer',
            'target_weight_kg' => 'decimal:2',
            'rest_seconds' => 'integer',
            'completed_sets' => 'integer',
        ];
    }

    public function coachingSession(): BelongsTo
    {
        return $this->belongsTo(CoachingSession::class);
    }
}

