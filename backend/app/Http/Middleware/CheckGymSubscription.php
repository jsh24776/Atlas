<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class CheckGymSubscription
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();

        if ($user && $user->gym) {
            $gym = $user->gym;

            // Allow subscription viewing, payment recording, and auth operations
            if (
                $request->is('api/v1/subscription*') ||
                $request->is('api/v1/admin/subscription*') ||
                $request->is('api/v1/auth*')
            ) {
                return $next($request);
            }

            if (! $gym->isSubscriptionActive()) {
                return response()->json([
                    'success' => false,
                    'error' => 'SUBSCRIPTION_EXPIRED',
                    'message' => 'Gym subscription or free trial has expired. Please renew to continue.',
                    'subscription_status' => $gym->subscription_status,
                    'trial_end_date' => $gym->trial_end_date?->toIso8601String(),
                    'expiration_date' => $gym->expiration_date?->toIso8601String(),
                ], Response::HTTP_PAYMENT_REQUIRED);
            }
        }

        return $next($request);
    }
}

