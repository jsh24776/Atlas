<?php

namespace App\Services;

use App\Enums\SubscriptionStatus;
use App\Models\Gym;
use App\Models\SubscriptionPayment;
use Carbon\Carbon;
use Exception;
use Illuminate\Support\Str;

class SubscriptionService
{
    /**
     * Submit a subscription payment for a gym.
     */
    public function recordPayment(Gym $gym, array $data): SubscriptionPayment
    {
        $now = Carbon::now();
        $referenceNumber = 'ATLAS-' . strtoupper(Str::random(8));

        $payment = SubscriptionPayment::create([
            'gym_id' => $gym->id,
            'subscription_id' => $gym->subscription_id ?? 'sub_' . $gym->id,
            'plan_id' => $data['plan_id'] ?? 'monthly_standard',
            'amount' => $data['amount'] ?? 149.00,
            'payment_method' => $data['payment_method'] ?? 'bankTransfer',
            'payment_status' => $data['payment_status'] ?? 'pending',
            'reference_number' => $referenceNumber,
            'bank_reference' => $data['bank_reference'] ?? null,
            'proof_path' => $data['proof_path'] ?? null,
        ]);

        if ($payment->payment_status === 'successful') {
            $this->applySuccessfulSubscription($gym, $payment);
        } elseif ($payment->payment_status === 'pending' && $gym->subscription_status !== SubscriptionStatus::Active->value) {
            $gym->subscription_status = SubscriptionStatus::PaymentPending->value;
            $gym->save();
        }

        return $payment;
    }

    /**
     * Apply successful subscription extension.
     */
    public function applySuccessfulSubscription(Gym $gym, SubscriptionPayment $payment): void
    {
        $now = Carbon::now();
        $currentExpiration = $gym->expiration_date ?? $gym->next_billing_date;

        $hasUnexpiredPaid = $gym->subscription_status === SubscriptionStatus::Active->value &&
            $currentExpiration &&
            $now->lessThan($currentExpiration);

        $renewalBase = ($hasUnexpiredPaid && $currentExpiration) ? $currentExpiration : $now;
        $nextBillingDate = $renewalBase->copy()->addMonth();

        $gym->subscription_status = SubscriptionStatus::Active->value;
        $gym->subscription_id = $payment->subscription_id;
        $gym->subscription_plan_id = $payment->plan_id;
        $gym->subscription_start_date = $hasUnexpiredPaid ? ($gym->subscription_start_date ?? $now) : $now;
        $gym->next_billing_date = $nextBillingDate;
        $gym->expiration_date = $nextBillingDate;
        $gym->save();
    }
}

