<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class CommissionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => (string) $this->id,
            'coachId' => (string) $this->coach_id,
            'coachName' => $this->coach?->name ?? 'Coach',
            'sessionId' => (string) $this->coaching_session_id,
            'clientName' => $this->client?->name ?? 'Client',
            'sessionRevenue' => (float) $this->session_revenue,
            'commissionAmount' => (float) $this->commission_amount,
            'status' => $this->status,
            'createdAt' => $this->created_at?->toIso8601String(),
            'paidAt' => $this->paid_at?->toIso8601String(),
        ];
    }
}

