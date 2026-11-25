<?php

namespace Tests\Feature;

use App\Models\ClientProfile;
use App\Models\Gym;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class CrossGymAccessTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_cannot_access_another_gyms_clients(): void
    {
        $now = Carbon::now();

        // Gym A
        $gymA = Gym::create([
            'slug' => 'gym_a',
            'name' => 'Gym Alpha',
            'email' => 'alpha@test.com',
            'subscription_status' => 'active',
            'trial_start_date' => $now,
            'trial_end_date' => $now->copy()->addDays(7),
        ]);

        $adminA = User::create([
            'gym_id' => $gymA->id,
            'role' => 'admin',
            'name' => 'Admin Alpha',
            'email' => 'admin.a@test.com',
            'password' => Hash::make('password123'),
            'is_active' => true,
        ]);

        $coachA = User::create([
            'gym_id' => $gymA->id,
            'role' => 'coach',
            'name' => 'Coach Alpha',
            'email' => 'coach.a@test.com',
            'password' => Hash::make('password123'),
            'is_active' => true,
        ]);

        $clientA = ClientProfile::create([
            'gym_id' => $gymA->id,
            'coach_id' => $coachA->id,
            'name' => 'Client Alpha',
            'age' => 25,
            'weight_kg' => 70,
            'is_active' => true,
        ]);

        // Gym B
        $gymB = Gym::create([
            'slug' => 'gym_b',
            'name' => 'Gym Beta',
            'email' => 'beta@test.com',
            'subscription_status' => 'active',
            'trial_start_date' => $now,
            'trial_end_date' => $now->copy()->addDays(7),
        ]);

        $adminB = User::create([
            'gym_id' => $gymB->id,
            'role' => 'admin',
            'name' => 'Admin Beta',
            'email' => 'admin.b@test.com',
            'password' => Hash::make('password123'),
            'is_active' => true,
        ]);

        $tokenB = $adminB->createToken('test_b')->plainTextToken;

        // Admin B should NOT see Client A in client list
        $listResponse = $this->withHeader('Authorization', "Bearer {$tokenB}")
            ->getJson('/api/v1/admin/clients');

        $listResponse->assertStatus(200)
            ->assertJsonMissing(['name' => 'Client Alpha']);

        // Admin B attempting direct ID access to Client A should receive 404
        $detailResponse = $this->withHeader('Authorization', "Bearer {$tokenB}")
            ->getJson("/api/v1/admin/clients/{$clientA->id}");

        $detailResponse->assertStatus(404);
    }
}

