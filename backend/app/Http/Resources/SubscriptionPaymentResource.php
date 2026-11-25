<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class SubscriptionPaymentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => (string) $this->id,
            'transactionId' => 'txn_' . $this->id,
            'gymId' => (string) $this->gym_id,
            'subscriptionId' => $this->subscription_id,
            'planId' => $this->plan_id,
            'amount' => (float) $this->amount,
            'paymentMethod' => $this->payment_method,
            'paymentStatus' => $this->payment_status,
            'referenceNumber' => $this->reference_number,
            'bankReference' => $this->bank_reference,
            'proofPath' => $this->proof_path,
            'createdAt' => $this->created_at?->toIso8601String(),
        ];
    }
}

