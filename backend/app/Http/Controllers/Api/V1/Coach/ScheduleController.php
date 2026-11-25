<?php

namespace App\Http\Controllers\Api\V1\Coach;

use App\Enums\SessionStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\CoachingSessionResource;
use App\Models\ClientProfile;
use App\Models\CoachingSession;
use App\Models\CoachingSessionExercise;
use App\Models\WorkoutProgram;
use App\Services\SessionCompletionService;
use Carbon\Carbon;
use Exception;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ScheduleController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $coach = $request->user();

        $query = CoachingSession::with(['client', 'workoutProgram', 'exercises'])
            ->where('gym_id', $coach->gym_id);

        if ($coach->isCoach()) {
            $query->where('coach_id', $coach->id);
        }

        if ($request->has('date')) {
            $query->whereDate('date', $request->date);
        }

        $sessions = $query->orderBy('date', 'desc')
            ->orderBy('start_time')
            ->get();

        return response()->json([
            'success' => true,
            'data' => CoachingSessionResource::collection($sessions),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $coach = $request->user();

        $validated = $request->validate([
            'client_id' => ['required', 'exists:client_profiles,id'],
            'workout_program_id' => ['required', 'exists:workout_programs,id'],
            'date' => ['required', 'date'],
            'start_time' => ['required', 'string', 'max:10'],
            'duration_minutes' => ['nullable', 'integer', 'min:15', 'max:240'],
            'location' => ['nullable', 'string', 'max:100'],
            'notes' => ['nullable', 'string'],
        ]);

        // Verify client belongs to this gym and is assigned to coach (or admin scheduling)
        $client = ClientProfile::where('gym_id', $coach->gym_id)
            ->where('id', $validated['client_id'])
            ->where('is_active', true)
            ->firstOrFail();

        if ($coach->isCoach() && $client->coach_id !== $coach->id) {
            return response()->json([
                'success' => false,
                'message' => 'Client is not assigned to you.',
            ], 403);
        }

        $program = WorkoutProgram::with('exercises')
            ->where('gym_id', $coach->gym_id)
            ->findOrFail($validated['workout_program_id']);

        $session = DB::transaction(function () use ($validated, $coach, $client, $program) {
            $session = CoachingSession::create([
                'gym_id' => $coach->gym_id,
                'client_id' => $client->id,
                'coach_id' => $coach->id,
                'workout_program_id' => $program->id,
                'workout_type' => $program->focus,
                'workout_program_title' => $program->title,
                'date' => Carbon::parse($validated['date'])->toDateString(),
                'start_time' => $validated['start_time'],
                'duration_minutes' => $validated['duration_minutes'] ?? $program->duration_minutes ?? 50,
                'status' => SessionStatus::Pending->value,
                'location' => $validated['location'] ?? 'Bay 1',
                'notes' => $validated['notes'] ?? null,
                'session_value' => 85.00,
            ]);

            // Snapshot template exercises to session exercises
            foreach ($program->exercises as $ex) {
                CoachingSessionExercise::create([
                    'coaching_session_id' => $session->id,
                    'name' => $ex->name,
                    'muscle_group' => $ex->muscle_group,
                    'target_sets' => $ex->target_sets,
                    'target_reps' => $ex->target_reps,
                    'target_weight_kg' => $ex->target_weight_kg,
                    'rest_seconds' => $ex->rest_seconds,
                    'completed_sets' => 0,
                ]);
            }

            return $session->load(['client', 'workoutProgram', 'exercises']);
        });

        return response()->json([
            'success' => true,
            'message' => 'Workout session scheduled successfully.',
            'data' => new CoachingSessionResource($session),
        ], 201);
    }

    public function updateStatus(int $id, Request $request): JsonResponse
    {
        $coach = $request->user();

        $session = CoachingSession::where('gym_id', $coach->gym_id)->findOrFail($id);

        if ($coach->isCoach() && $session->coach_id !== $coach->id) {
            return response()->json(['success' => false, 'message' => 'Unauthorized.'], 403);
        }

        $validated = $request->validate([
            'status' => ['required', 'string', 'in:pending,inProgress,cancelled'],
        ]);

        $session->status = $validated['status'];
        $session->save();

        return response()->json([
            'success' => true,
            'message' => 'Session status updated.',
            'data' => new CoachingSessionResource($session->load(['client', 'workoutProgram', 'exercises'])),
        ]);
    }

    /**
     * Complete workout session with atomic deduction and commission generation.
     */
    public function complete(int $id, Request $request, SessionCompletionService $completionService): JsonResponse
    {
        $coach = $request->user();

        try {
            $result = $completionService->complete($id, $coach);

            return response()->json([
                'success' => true,
                'message' => 'Workout session completed. 1 session deducted, coach commission generated.',
                'data' => [
                    'session' => new CoachingSessionResource($result['session']),
                    'remainingSessions' => $result['client']->remaining_sessions,
                    'commissionAmount' => (float) $result['commission']->commission_amount,
                ],
            ]);
        } catch (Exception $e) {
            return response()->json([
                'success' => false,
                'message' => $e->getMessage(),
            ], 422);
        }
    }
}

