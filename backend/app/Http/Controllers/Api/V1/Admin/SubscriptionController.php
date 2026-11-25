<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Resources\GymResource;
use App\Http\Resources\SubscriptionPaymentResource;
use App\Models\Gym;
use App\Models\SubscriptionPayment;
use App\Services\SubscriptionService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SubscriptionController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $gym = Gym::findOrFail($request->user()->gym_id);

        return response()->json([
            'success' => true,
            'data' => new GymResource($gym),
        ]);
    }

    public function payment(Request $request, SubscriptionService $subscriptionService): JsonResponse
    {
        $validated = $request->validate([
            'plan_id' => ['nullable', 'string'],
            'amount' => ['nullable', 'numeric', 'min:0'],
            'payment_method' => ['required', 'string', 'in:bankTransfer,creditCard'],
            'payment_status' => ['required', 'string', 'in:pending,successful,failed,cancelled'],
            'bank_reference' => ['nullable', 'string', 'max:100'],
            'proof_path' => ['nullable', 'string', 'max:500'],
        ]);

        $gym = Gym::findOrFail($request->user()->gym_id);
        $payment = $subscriptionService->recordPayment($gym, $validated);

        return response()->json([
            'success' => true,
            'message' => 'Subscription payment processed.',
            'gym' => new GymResource($gym->fresh()),
            'payment' => new SubscriptionPaymentResource($payment),
        ], 201);
    }

    public function history(Request $request): JsonResponse
    {
        $payments = SubscriptionPayment::where('gym_id', $request->user()->gym_id)
            ->orderBy('created_at', 'desc')
            ->get();

        return response()->json([
            'success' => true,
            'data' => SubscriptionPaymentResource::collection($payments),
        ]);
    }
}

