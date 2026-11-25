<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PackageResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => (string) $this->id,
            'title' => $this->title,
            'totalSessions' => (int) $this->total_sessions,
            'price' => (float) $this->price,
            'isActive' => (bool) $this->is_active,
            'description' => $this->description ?? '',
        ];
    }
}

