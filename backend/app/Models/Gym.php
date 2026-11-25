<?php

namespace App\Models;

use App\Enums\SubscriptionStatus;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class Gym extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = [
        'slug',
        'name',
        'email',
        'contact_number',
        'address',
        'gym_type',
        'logo_path',
        'subscription_status',
        'subscription_id',
        'subscription_plan_id',
        'trial_start_date',
        'trial_end_date',
        'subscription_start_date',
        'next_billing_date',
        'expiration_date',
        'owner_id',
    ];

    protected function casts(): array
    {
        return [
            'trial_start_date' => 'datetime',
            'trial_end_date' => 'datetime',
            'subscription_start_date' => 'datetime',
            'next_billing_date' => 'datetime',
            'expiration_date' => 'datetime',
        ];
    }

    public function users(): HasMany
    {
        return $this->hasMany(User::class);
    }

    public function coaches(): HasMany
    {
        return $this->hasMany(User::class)->where('role', 'coach');
    }

    public function clients(): HasMany
    {
        return $this->hasMany(ClientProfile::class);
    }

    public function packages(): HasMany
    {
        return $this->hasMany(Package::class);
    }

    public function payments(): HasMany
    {
        return $this->hasMany(Payment::class);
    }

    public function coachingSessions(): HasMany
    {
        return $this->hasMany(CoachingSession::class);
    }

    public function commissions(): HasMany
    {
        return $this->hasMany(Commission::class);
    }

    public function subscriptionPayments(): HasMany
    {
        return $this->hasMany(SubscriptionPayment::class);
    }

    public function isSubscriptionActive(): bool
    {
        $now = Carbon::now();

        if ($this->subscription_status === SubscriptionStatus::Active->value) {
            $paidExpiration = $this->expiration_date ?? $this->next_billing_date;
            if ($paidExpiration && $now->greaterThanOrEqualTo($paidExpiration)) {
                return false;
            }
            return true;
        }

        if (in_array($this->subscription_status, [SubscriptionStatus::FreeTrial->value, SubscriptionStatus::PaymentPending->value])) {
            return $now->between($this->trial_start_date, $this->trial_end_date);
        }

        return false;
    }

    public function trialRemainingSeconds(): int
    {
        $now = Carbon::now();
        if ($now->greaterThanOrEqualTo($this->trial_end_date)) {
            return 0;
        }
        return $now->diffInSeconds($this->trial_end_date);
    }
}

