<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => (string) $this->id,
            'gymId' => $this->gym?->slug ?? (string) $this->gym_id,
            'role' => $this->role,
            'name' => $this->name,
            'email' => $this->email,
            'username' => $this->username,
            'phone' => $this->phone,
            'avatarUrl' => $this->avatar_url,
            'isActive' => (bool) $this->is_active,
            'passwordChangeRequired' => (bool) $this->password_change_required,
            'createdAt' => $this->created_at?->toIso8601String(),
        ];
    }
}

