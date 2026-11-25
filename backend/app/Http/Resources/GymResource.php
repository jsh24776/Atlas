<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class GymResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->slug,
            'gymId' => $this->slug,
            'gymName' => $this->name,
            'gymEmail' => $this->email,
            'contactNumber' => $this->contact_number ?? '',
            'address' => $this->address ?? '',
            'gymType' => $this->gym_type,
            'logoPath' => $this->logo_path,
            'subscriptionStatus' => $this->subscription_status,
            'subscriptionId' => $this->subscription_id,
            'subscriptionPlanId' => $this->subscription_plan_id,
            'trialStartDate' => $this->trial_start_date?->toIso8601String(),
            'trialEndDate' => $this->trial_end_date?->toIso8601String(),
            'subscriptionStartDate' => $this->subscription_start_date?->toIso8601String(),
            'nextBillingDate' => $this->next_billing_date?->toIso8601String(),
            'expirationDate' => $this->expiration_date?->toIso8601String(),
            'isSubscriptionActive' => $this->isSubscriptionActive(),
            'trialRemainingSeconds' => $this->trialRemainingSeconds(),
        ];
    }
}

