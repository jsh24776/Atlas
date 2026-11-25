<?php

namespace Tests\Feature;

use App\Models\Gym;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class AuthTest extends TestCase
{
    use RefreshDatabase;

    private Gym $gym;

    protected function setUp(): void
    {
        parent::setUp();

        $this->gym = Gym::create([
            'slug' => 'test_gym',
            'name' => 'Test Gym',
            'email' => 'admin@test.com',
            'subscription_status' => 'active',
            'trial_start_date' => Carbon::now()->subDays(1),
            'trial_end_date' => Carbon::now()->addDays(6),
            'expiration_date' => Carbon::now()->addMonth(),
        ]);
    }

    public function test_valid_admin_login(): void
    {
        User::create([
            'gym_id' => $this->gym->id,
            'role' => 'admin',
            'name' => 'Admin User',
            'email' => 'admin@test.com',
            'password' => Hash::make('password123'),
            'is_active' => true,
        ]);

        $response = $this->postJson('/api/v1/auth/login', [
            'email' => 'admin@test.com',
            'password' => 'password123',
        ]);

        $response->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonStructure(['token', 'user', 'gym']);
    }

    public function test_invalid_login_returns_401(): void
    {
        $response = $this->postJson('/api/v1/auth/login', [
            'email' => 'admin@test.com',
            'password' => 'wrongpassword',
        ]);

        $response->assertStatus(401)
            ->assertJsonPath('success', false);
    }

    public function test_deactivated_user_cannot_login(): void
    {
        User::create([
            'gym_id' => $this->gym->id,
            'role' => 'coach',
            'name' => 'Deactivated Coach',
            'email' => 'inactive@test.com',
            'password' => Hash::make('password123'),
            'is_active' => false,
        ]);

        $response = $this->postJson('/api/v1/auth/login', [
            'email' => 'inactive@test.com',
            'password' => 'password123',
        ]);

        $response->assertStatus(403);
    }

    public function test_register_new_gym_and_owner(): void
    {
        $response = $this->postJson('/api/v1/auth/register', [
            'gym_name' => 'Apex Athletics',
            'gym_email' => 'info@apex.com',
            'owner_name' => 'John Apex',
            'owner_email' => 'owner@apex.com',
            'password' => 'securepass123',
        ]);

        $response->assertStatus(201)
            ->assertJsonPath('success', true)
            ->assertJsonStructure(['token', 'user', 'gym']);

        $this->assertDatabaseHas('gyms', ['name' => 'Apex Athletics']);
        $this->assertDatabaseHas('users', ['email' => 'owner@apex.com', 'role' => 'admin']);
    }

    public function test_change_password_endpoint(): void
    {
        $user = User::create([
            'gym_id' => $this->gym->id,
            'role' => 'coach',
            'name' => 'Coach New',
            'email' => 'coachnew@test.com',
            'password' => Hash::make('temp12345'),
            'password_change_required' => true,
            'is_active' => true,
        ]);

        $token = $user->createToken('test')->plainTextToken;

        $response = $this->withHeader('Authorization', "Bearer {$token}")
            ->postJson('/api/v1/auth/change-password', [
                'new_password' => 'brandNewPassword123',
            ]);

        $response->assertStatus(200)
            ->assertJsonPath('success', true);

        $this->assertTrue(Hash::check('brandNewPassword123', $user->fresh()->password));
        $this->assertFalse($user->fresh()->password_change_required);
    }
}

