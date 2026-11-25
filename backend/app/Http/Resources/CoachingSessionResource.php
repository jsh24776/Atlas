<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class CoachingSessionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => (string) $this->id,
            'clientId' => (string) $this->client_id,
            'clientName' => $this->client?->name ?? 'Client',
            'coachId' => (string) $this->coach_id,
            'workoutType' => $this->workout_type,
            'workoutProgramId' => $this->workout_program_id ? (string) $this->workout_program_id : null,
            'workoutProgramTitle' => $this->workout_program_title ?? $this->workoutProgram?->title,
            'workoutExercises' => $this->exercises->map(fn ($ex) => [
                'id' => (string) $ex->id,
                'name' => $ex->name,
                'muscleGroup' => $ex->muscle_group,
                'targetSets' => (int) $ex->target_sets,
                'targetReps' => (string) $ex->target_reps,
                'targetWeightKg' => (float) $ex->target_weight_kg,
                'restSeconds' => (int) $ex->rest_seconds,
                'completedSets' => (int) $ex->completed_sets,
            ])->values(),
            'date' => $this->date->toIso8601String(),
            'startTime' => $this->start_time,
            'durationMinutes' => (int) $this->duration_minutes,
            'status' => $this->status,
            'location' => $this->location ?? 'Bay 1',
            'notes' => $this->notes,
            'sessionValue' => (float) $this->session_value,
            'completedAt' => $this->completed_at?->toIso8601String(),
        ];
    }
}

