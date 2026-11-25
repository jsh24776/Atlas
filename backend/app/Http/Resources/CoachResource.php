<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class CoachResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $profile = $this->coachProfile;

        return [
            'id' => (string) $this->id,
            'name' => $this->name,
            'email' => $this->email,
            'phone' => $this->phone ?? '',
            'specialty' => $profile?->specialty ?? 'Personal Trainer',
            'avatarUrl' => $this->avatar_url,
            'isActive' => (bool) $this->is_active,
            'commissionType' => $profile?->commission_type ?? 'percentage',
            'commissionRate' => (float) ($profile?->commission_rate ?? 0.40),
            'joinedDate' => ($profile?->joined_date ?? $this->created_at)?->toIso8601String(),
            'certifications' => $profile?->certifications ?? ['NSCA-CSCS', 'CPR/AED'],
        ];
    }
}

