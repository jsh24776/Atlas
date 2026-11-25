<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\PaymentStatus;
use App\Enums\SessionStatus;
use App\Http\Controllers\Controller;
use App\Models\ClientProfile;
use App\Models\CoachingSession;
use App\Models\Commission;
use App\Models\Package;
use App\Models\Payment;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ReportController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $gymId = $request->user()->gym_id;

        // Coach performance
        $coaches = User::with('coachProfile')
            ->where('gym_id', $gymId)
            ->where('role', 'coach')
            ->get();

        $coachPerformance = $coaches->map(function ($coach) use ($gymId) {
            $sessionsCount = CoachingSession::where('gym_id', $gymId)
                ->where('coach_id', $coach->id)
                ->where('status', SessionStatus::Completed->value)
                ->count();

            $earnings = (float) Commission::where('gym_id', $gymId)
                ->where('coach_id', $coach->id)
                ->sum('commission_amount');

            $clientsCount = ClientProfile::where('gym_id', $gymId)
                ->where('coach_id', $coach->id)
                ->where('is_active', true)
                ->count();

            return [
                'coach_id' => (string) $coach->id,
                'name' => $coach->name,
                'specialty' => $coach->coachProfile?->specialty ?? 'Personal Trainer',
                'completed_sessions' => $sessionsCount,
                'total_earnings' => $earnings,
                'active_clients' => $clientsCount,
            ];
        });

        // Package utilization
        $packages = Package::where('gym_id', $gymId)->get();
        $packageUtilization = $packages->map(function ($pkg) use ($gymId) {
            $soldCount = Payment::where('gym_id', $gymId)
                ->where('package_id', $pkg->id)
                ->where('status', PaymentStatus::Paid->value)
                ->count();

            return [
                'package_id' => (string) $pkg->id,
                'title' => $pkg->title,
                'price' => (float) $pkg->price,
                'sold_count' => $soldCount,
                'total_revenue' => (float) ($soldCount * $pkg->price),
            ];
        });

        return response()->json([
            'success' => true,
            'data' => [
                'coach_performance' => $coachPerformance,
                'package_utilization' => $packageUtilization,
            ],
        ]);
    }
}

