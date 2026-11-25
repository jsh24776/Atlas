<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ClientResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => (string) $this->id,
            'name' => $this->name,
            'age' => (int) $this->age,
            'weightKg' => (float) $this->weight_kg,
            'level' => $this->level,
            'goal' => $this->goal,
            'phone' => $this->phone ?? '',
            'email' => $this->email ?? '',
            'currentWorkoutType' => $this->current_workout_type,
            'weightHistory' => $this->weightLogs->map(fn ($log) => [
                'date' => $log->date->toIso8601String(),
                'weightKg' => (float) $log->weight_kg,
            ])->values(),
            'pastWorkouts' => $this->coachingSessions
                ->where('status', 'completed')
                ->pluck('workout_program_title')
                ->filter()
                ->values(),
            'assignedExercises' => [],
            'restrictions' => $this->restrictions,
            'coachId' => (string) $this->coach_id,
            'packageId' => $this->package_id ? (string) $this->package_id : 'pkg_10',
            'isActive' => (bool) $this->is_active,
            'totalSessionsPurchased' => (int) $this->total_sessions_purchased,
            'remainingSessions' => (int) $this->remaining_sessions,
            'completedSessionsCount' => (int) $this->completed_sessions_count,
            'paymentStatus' => $this->payment_status,
        ];
    }
}

