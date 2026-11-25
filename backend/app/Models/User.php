<?php

namespace App\Models;

use App\Enums\UserRole;
use App\Models\Traits\BelongsToGym;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable, SoftDeletes, BelongsToGym;

    protected $fillable = [
        'gym_id',
        'role',
        'name',
        'email',
        'username',
        'phone',
        'avatar_url',
        'is_active',
        'password_change_required',
        'password',
    ];

    protected $hidden = [
        'password',
        'remember_token',
    ];

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'is_active' => 'boolean',
            'password_change_required' => 'boolean',
        ];
    }

    public function isAdmin(): bool
    {
        return $this->role === UserRole::Admin->value;
    }

    public function isCoach(): bool
    {
        return $this->role === UserRole::Coach->value;
    }

    public function coachProfile(): HasOne
    {
        return $this->hasOne(CoachProfile::class);
    }

    public function assignedClients(): HasMany
    {
        return $this->hasMany(ClientProfile::class, 'coach_id');
    }

    public function coachingSessions(): HasMany
    {
        return $this->hasMany(CoachingSession::class, 'coach_id');
    }

    public function commissions(): HasMany
    {
        return $this->hasMany(Commission::class, 'coach_id');
    }
}
