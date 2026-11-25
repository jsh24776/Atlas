<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PaymentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => (string) $this->id,
            'clientId' => (string) $this->client_id,
            'clientName' => $this->client?->name ?? 'Client',
            'packageId' => (string) ($this->package_id ?? ''),
            'packageTitle' => $this->package?->title ?? 'Session Package',
            'amount' => (float) $this->amount,
            'status' => $this->status,
            'date' => $this->date->toIso8601String(),
            'paymentMethod' => $this->payment_method ?? 'Credit Card',
            'referenceNumber' => $this->reference_number,
        ];
    }
}

