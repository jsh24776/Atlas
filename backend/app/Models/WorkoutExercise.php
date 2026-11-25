<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class WorkoutExercise extends Model
{
    use HasFactory;

    protected $fillable = [
        'workout_program_id',
        'name',
        'muscle_group',
        'target_sets',
        'target_reps',
        'target_weight_kg',
        'rest_seconds',
        'order_index',
        'instructions',
        'notes',
    ];

    protected function casts(): array
    {
        return [
            'target_sets' => 'integer',
            'target_weight_kg' => 'decimal:2',
            'rest_seconds' => 'integer',
            'order_index' => 'integer',
        ];
    }

    public function workoutProgram(): BelongsTo
    {
        return $this->belongsTo(WorkoutProgram::class);
    }
}

