<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Services\DashboardMetricsService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class OverviewController extends Controller
{
    public function index(Request $request, DashboardMetricsService $metricsService): JsonResponse
    {
        $gymId = $request->user()->gym_id;
        $metrics = $metricsService->getAdminMetrics($gymId);

        return response()->json([
            'success' => true,
            'data' => $metrics,
        ]);
    }
}

