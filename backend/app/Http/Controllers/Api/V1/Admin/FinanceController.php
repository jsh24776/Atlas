<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\PaymentStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\PaymentResource;
use App\Models\AuditLog;
use App\Models\ClientProfile;
use App\Models\Package;
use App\Models\Payment;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class FinanceController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $gymId = $request->user()->gym_id;

        $query = Payment::with(['client', 'package'])
            ->where('gym_id', $gymId);

        if ($request->has('status')) {
            $query->where('status', $request->status);
        }

        if ($request->has('client_id')) {
            $query->where('client_id', $request->client_id);
        }

        $payments = $query->orderBy('date', 'desc')->get();

        $totalRevenue = (float) Payment::where('gym_id', $gymId)
            ->where('status', PaymentStatus::Paid->value)
            ->sum('amount');

        $pendingAmount = (float) Payment::where('gym_id', $gymId)
            ->where('status', PaymentStatus::Pending->value)
            ->sum('amount');

        return response()->json([
            'success' => true,
            'summary' => [
                'total_revenue' => $totalRevenue,
                'pending_amount' => $pendingAmount,
            ],
            'data' => PaymentResource::collection($payments),
        ]);
    }

    public function storePayment(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'client_id' => ['required', 'exists:client_profiles,id'],
            'package_id' => ['nullable', 'exists:packages,id'],
            'amount' => ['required', 'numeric', 'min:0'],
            'status' => ['required', 'string', 'in:paid,pending,partial,refunded'],
            'payment_method' => ['nullable', 'string', 'max:50'],
            'reference_number' => ['nullable', 'string', 'max:100'],
            'date' => ['nullable', 'date'],
        ]);

        $gymId = $request->user()->gym_id;

        $payment = DB::transaction(function () use ($validated, $gymId, $request) {
            $client = ClientProfile::where('gym_id', $gymId)
                ->where('id', $validated['client_id'])
                ->lockForUpdate()
                ->firstOrFail();

            $package = null;
            if (! empty($validated['package_id'])) {
                $package = Package::where('gym_id', $gymId)->find($validated['package_id']);
            }

            $payment = Payment::create([
                'gym_id' => $gymId,
                'client_id' => $client->id,
                'package_id' => $package?->id,
                'amount' => $validated['amount'],
                'status' => $validated['status'],
                'date' => isset($validated['date']) ? Carbon::parse($validated['date']) : Carbon::now(),
                'payment_method' => $validated['payment_method'] ?? 'Credit Card',
                'reference_number' => $validated['reference_number'] ?? null,
            ]);

            // If payment is marked as PAID and a package was purchased, credit client sessions
            if ($payment->status === PaymentStatus::Paid->value && $package) {
                $client->package_id = $package->id;
                $client->total_sessions_purchased += $package->total_sessions;
                $client->remaining_sessions += $package->total_sessions;
                $client->payment_status = PaymentStatus::Paid->value;
                $client->save();
            }

            AuditLog::create([
                'gym_id' => $gymId,
                'user_id' => $request->user()->id,
                'action' => 'payment.recorded',
                'entity_type' => Payment::class,
                'entity_id' => (string) $payment->id,
                'payload' => [
                    'amount' => $payment->amount,
                    'status' => $payment->status,
                    'client_id' => $client->id,
                ],
                'ip_address' => $request->ip(),
            ]);

            return $payment->load(['client', 'package']);
        });

        return response()->json([
            'success' => true,
            'message' => 'Payment recorded successfully.',
            'data' => new PaymentResource($payment),
        ], 201);
    }
}

