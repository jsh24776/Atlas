<?php

namespace App\Http\Controllers\Api\V1\Coach;

use App\Http\Controllers\Controller;
use App\Http\Resources\CoachingSessionResource;
use App\Models\CoachingSession;
use App\Services\DashboardMetricsService;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    public function index(Request $request, DashboardMetricsService $metricsService): JsonResponse
    {
        $coach = $request->user();
        $metrics = $metricsService->getCoachMetrics($coach);

        $today = Carbon::now()->toDateString();
        $todaySessions = CoachingSession::with(['client', 'workoutProgram', 'exercises'])
            ->where('gym_id', $coach->gym_id)
            ->where('coach_id', $coach->id)
            ->whereDate('date', $today)
            ->orderBy('start_time')
            ->get();

        return response()->json([
            'success' => true,
            'metrics' => $metrics,
            'today_sessions' => CoachingSessionResource::collection($todaySessions),
        ]);
    }
}

