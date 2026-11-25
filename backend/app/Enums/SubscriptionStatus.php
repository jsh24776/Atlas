<?php

namespace App\Enums;

enum SubscriptionStatus: string
{
    case FreeTrial = 'free_trial';
    case Active = 'active';
    case PaymentPending = 'payment_pending';
    case Expired = 'expired';
    case Cancelled = 'cancelled';
}

