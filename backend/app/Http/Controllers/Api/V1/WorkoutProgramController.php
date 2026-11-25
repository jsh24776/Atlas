<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\WorkoutProgramResource;
use App\Models\WorkoutExercise;
use App\Models\WorkoutProgram;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class WorkoutProgramController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $programs = WorkoutProgram::with('exercises')
            ->where('gym_id', $request->user()->gym_id)
            ->orderBy('title')
            ->get();

        return response()->json([
            'success' => true,
            'data' => WorkoutProgramResource::collection($programs),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'title' => ['required', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
            'focus' => ['required', 'string'],
            'duration_minutes' => ['nullable', 'integer', 'min:10', 'max:240'],
            'difficulty' => ['nullable', 'string', 'max:50'],
            'exercises' => ['required', 'array', 'min:1'],
            'exercises.*.name' => ['required', 'string', 'max:255'],
            'exercises.*.muscleGroup' => ['nullable', 'string', 'max:100'],
            'exercises.*.muscle_group' => ['nullable', 'string', 'max:100'],
            'exercises.*.targetSets' => ['nullable', 'integer', 'min:1'],
            'exercises.*.target_sets' => ['nullable', 'integer', 'min:1'],
            'exercises.*.targetReps' => ['nullable', 'string', 'max:50'],
            'exercises.*.target_reps' => ['nullable', 'string', 'max:50'],
            'exercises.*.targetWeightKg' => ['nullable', 'numeric'],
            'exercises.*.target_weight_kg' => ['nullable', 'numeric'],
            'exercises.*.restSeconds' => ['nullable', 'integer'],
            'exercises.*.rest_seconds' => ['nullable', 'integer'],
        ]);

        $gymId = $request->user()->gym_id;

        $program = DB::transaction(function () use ($validated, $gymId, $request) {
            $program = WorkoutProgram::create([
                'gym_id' => $gymId,
                'created_by_user_id' => $request->user()->id,
                'title' => trim($validated['title']),
                'description' => $validated['description'] ?? '',
                'focus' => $validated['focus'],
                'duration_minutes' => $validated['duration_minutes'] ?? 50,
                'difficulty' => $validated['difficulty'] ?? 'Intermediate',
            ]);

            foreach ($validated['exercises'] as $index => $exData) {
                WorkoutExercise::create([
                    'workout_program_id' => $program->id,
                    'name' => trim($exData['name']),
                    'muscle_group' => $exData['muscleGroup'] ?? $exData['muscle_group'] ?? 'Full Body',
                    'target_sets' => $exData['targetSets'] ?? $exData['target_sets'] ?? 3,
                    'target_reps' => (string) ($exData['targetReps'] ?? $exData['target_reps'] ?? '8-12'),
                    'target_weight_kg' => $exData['targetWeightKg'] ?? $exData['target_weight_kg'] ?? 80.00,
                    'rest_seconds' => $exData['restSeconds'] ?? $exData['rest_seconds'] ?? 120,
                    'order_index' => $index,
                ]);
            }

            return $program->load('exercises');
        });

        return response()->json([
            'success' => true,
            'message' => 'Workout program created successfully.',
            'data' => new WorkoutProgramResource($program),
        ], 201);
    }

    public function show(int $id, Request $request): JsonResponse
    {
        $program = WorkoutProgram::with('exercises')
            ->where('gym_id', $request->user()->gym_id)
            ->findOrFail($id);

        return response()->json([
            'success' => true,
            'data' => new WorkoutProgramResource($program),
        ]);
    }

    public function update(int $id, Request $request): JsonResponse
    {
        $program = WorkoutProgram::with('exercises')
            ->where('gym_id', $request->user()->gym_id)
            ->findOrFail($id);

        $validated = $request->validate([
            'title' => ['sometimes', 'required', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
            'focus' => ['sometimes', 'required', 'string'],
            'duration_minutes' => ['nullable', 'integer', 'min:10'],
            'difficulty' => ['nullable', 'string', 'max:50'],
            'exercises' => ['nullable', 'array'],
            'exercises.*.name' => ['required', 'string', 'max:255'],
            'exercises.*.muscleGroup' => ['nullable', 'string', 'max:100'],
            'exercises.*.muscle_group' => ['nullable', 'string', 'max:100'],
            'exercises.*.targetSets' => ['nullable', 'integer', 'min:1'],
            'exercises.*.target_sets' => ['nullable', 'integer', 'min:1'],
            'exercises.*.targetReps' => ['nullable', 'string', 'max:50'],
            'exercises.*.target_reps' => ['nullable', 'string', 'max:50'],
            'exercises.*.targetWeightKg' => ['nullable', 'numeric'],
            'exercises.*.target_weight_kg' => ['nullable', 'numeric'],
            'exercises.*.restSeconds' => ['nullable', 'integer'],
            'exercises.*.rest_seconds' => ['nullable', 'integer'],
        ]);

        DB::transaction(function () use ($program, $validated) {
            $program->update(array_filter([
                'title' => $validated['title'] ?? null,
                'description' => array_key_exists('description', $validated) ? $validated['description'] : null,
                'focus' => $validated['focus'] ?? null,
                'duration_minutes' => $validated['duration_minutes'] ?? null,
                'difficulty' => $validated['difficulty'] ?? null,
            ], fn ($v) => $v !== null));

            if (! empty($validated['exercises'])) {
                $program->exercises()->delete();
                foreach ($validated['exercises'] as $index => $exData) {
                    WorkoutExercise::create([
                        'workout_program_id' => $program->id,
                        'name' => trim($exData['name']),
                        'muscle_group' => $exData['muscleGroup'] ?? $exData['muscle_group'] ?? 'Full Body',
                        'target_sets' => $exData['targetSets'] ?? $exData['target_sets'] ?? 3,
                        'target_reps' => (string) ($exData['targetReps'] ?? $exData['target_reps'] ?? '8-12'),
                        'target_weight_kg' => $exData['targetWeightKg'] ?? $exData['target_weight_kg'] ?? 80.00,
                        'rest_seconds' => $exData['restSeconds'] ?? $exData['rest_seconds'] ?? 120,
                        'order_index' => $index,
                    ]);
                }
            }
        });

        return response()->json([
            'success' => true,
            'message' => 'Workout program updated successfully.',
            'data' => new WorkoutProgramResource($program->fresh('exercises')),
        ]);
    }

    public function destroy(int $id, Request $request): JsonResponse
    {
        $program = WorkoutProgram::where('gym_id', $request->user()->gym_id)->findOrFail($id);
        $program->delete();

        return response()->json([
            'success' => true,
            'message' => 'Workout program deleted successfully.',
        ]);
    }
}

