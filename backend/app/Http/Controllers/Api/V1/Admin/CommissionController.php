<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\CommissionStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\CommissionResource;
use App\Models\Commission;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CommissionController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Commission::with(['coach', 'client', 'coachingSession'])
            ->where('gym_id', $request->user()->gym_id);

        if ($request->has('status')) {
            $query->where('status', $request->status);
        }

        if ($request->has('coach_id')) {
            $query->where('coach_id', $request->coach_id);
        }

        $commissions = $query->orderBy('created_at', 'desc')->get();

        return response()->json([
            'success' => true,
            'data' => CommissionResource::collection($commissions),
        ]);
    }

    public function updateStatus(int $id, Request $request): JsonResponse
    {
        $validated = $request->validate([
            'status' => ['required', 'string', 'in:pending,approved,paid'],
        ]);

        $commission = Commission::where('gym_id', $request->user()->gym_id)->findOrFail($id);

        $commission->status = $validated['status'];
        if ($validated['status'] === CommissionStatus::Paid->value) {
            $commission->paid_at = Carbon::now();
        } else {
            $commission->paid_at = null;
        }
        $commission->save();

        return response()->json([
            'success' => true,
            'message' => 'Commission status updated.',
            'data' => new CommissionResource($commission->load(['coach', 'client'])),
        ]);
    }

    public function approveAll(Request $request): JsonResponse
    {
        $updatedCount = Commission::where('gym_id', $request->user()->gym_id)
            ->where('status', CommissionStatus::Pending->value)
            ->update(['status' => CommissionStatus::Approved->value]);

        return response()->json([
            'success' => true,
            'message' => "Approved {$updatedCount} pending commissions.",
        ]);
    }
}

