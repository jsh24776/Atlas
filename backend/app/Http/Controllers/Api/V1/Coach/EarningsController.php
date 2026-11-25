<?php

namespace App\Http\Controllers\Api\V1\Coach;

use App\Enums\CommissionStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\CommissionResource;
use App\Models\Commission;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class EarningsController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $coach = $request->user();

        $commissions = Commission::with(['client', 'coachingSession'])
            ->where('gym_id', $coach->gym_id)
            ->where('coach_id', $coach->id)
            ->orderBy('created_at', 'desc')
            ->get();

        $totalEarned = (float) $commissions->sum('commission_amount');
        $pendingPayout = (float) $commissions->where('status', CommissionStatus::Pending->value)->sum('commission_amount');
        $paidAmount = (float) $commissions->where('status', CommissionStatus::Paid->value)->sum('commission_amount');

        return response()->json([
            'success' => true,
            'summary' => [
                'total_earned' => $totalEarned,
                'pending_payout' => $pendingPayout,
                'paid_amount' => $paidAmount,
            ],
            'commissions' => CommissionResource::collection($commissions),
        ]);
    }
}

