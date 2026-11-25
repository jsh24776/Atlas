<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class WorkoutProgramResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => (string) $this->id,
            'title' => $this->title,
            'description' => $this->description ?? '',
            'focus' => $this->focus,
            'durationMinutes' => (int) $this->duration_minutes,
            'difficulty' => $this->difficulty,
            'exercises' => $this->exercises->map(fn ($ex) => [
                'id' => (string) $ex->id,
                'name' => $ex->name,
                'muscleGroup' => $ex->muscle_group,
                'targetSets' => (int) $ex->target_sets,
                'targetReps' => (string) $ex->target_reps,
                'targetWeightKg' => (float) $ex->target_weight_kg,
                'restSeconds' => (int) $ex->rest_seconds,
                'completedSets' => 0,
            ])->values(),
        ];
    }
}

