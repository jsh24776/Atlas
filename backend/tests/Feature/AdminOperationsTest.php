<?php

namespace Tests\Feature;

use App\Models\ClientProfile;
use App\Models\Gym;
use App\Models\Package;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class AdminOperationsTest extends TestCase
{
    use RefreshDatabase;

    private Gym $gym;
    private User $admin;
    private User $coach;
    private string $adminToken;

    protected function setUp(): void
    {
        parent::setUp();

        $this->gym = Gym::create([
            'slug' => 'test_gym',
            'name' => 'Atlas Test Gym',
            'email' => 'admin@atlas.com',
            'subscription_status' => 'active',
            'trial_start_date' => Carbon::now()->subDays(1),
            'trial_end_date' => Carbon::now()->addDays(6),
            'expiration_date' => Carbon::now()->addMonth(),
        ]);

        $this->admin = User::create([
            'gym_id' => $this->gym->id,
            'role' => 'admin',
            'name' => 'Atlas Admin',
            'email' => 'admin@atlas.com',
            'password' => Hash::make('password123'),
            'is_active' => true,
        ]);

        $this->coach = User::create([
            'gym_id' => $this->gym->id,
            'role' => 'coach',
            'name' => 'Alex Vance',
            'email' => 'alex@atlas.com',
            'password' => Hash::make('password123'),
            'is_active' => true,
        ]);

        $this->adminToken = $this->admin->createToken('test')->plainTextToken;
    }

    public function test_admin_can_create_and_manage_coach(): void
    {
        $response = $this->withHeader('Authorization', "Bearer {$this->adminToken}")
            ->postJson('/api/v1/admin/coaches', [
                'name' => 'Elena Rostova',
                'email' => 'elena@atlas.com',
                'phone' => '+1 555 1234',
                'specialty' => 'Olympic Lifting',
                'commission_type' => 'percentage',
                'commission_rate' => 0.45,
                'temporary_password' => 'tempPass123',
            ]);

        $response->assertStatus(201)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.name', 'Elena Rostova');

        $coachId = $response->json('data.id');

        // Toggle active
        $toggleResponse = $this->withHeader('Authorization', "Bearer {$this->adminToken}")
            ->patchJson("/api/v1/admin/coaches/{$coachId}/toggle-active");

        $toggleResponse->assertStatus(200)
            ->assertJsonPath('data.isActive', false);
    }

    public function test_admin_can_create_update_and_reassign_client(): void
    {
        $package = Package::create([
            'gym_id' => $this->gym->id,
            'title' => '10-Session Core',
            'total_sessions' => 10,
            'price' => 800.00,
            'is_active' => true,
        ]);

        // Create client
        $createResponse = $this->withHeader('Authorization', "Bearer {$this->adminToken}")
            ->postJson('/api/v1/admin/clients', [
                'name' => 'Marcus Vance',
                'email' => 'marcus@client.com',
                'phone' => '+1 555 9876',
                'age' => 28,
                'weight_kg' => 82.5,
                'level' => 'Intermediate',
                'goal' => 'Hypertrophy',
                'coach_id' => $this->coach->id,
                'package_id' => $package->id,
                'total_sessions_purchased' => 10,
                'remaining_sessions' => 10,
            ]);

        $createResponse->assertStatus(201)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.name', 'Marcus Vance')
            ->assertJsonPath('data.remainingSessions', 10);

        $clientId = $createResponse->json('data.id');

        // Create second coach and reassign
        $coach2 = User::create([
            'gym_id' => $this->gym->id,
            'role' => 'coach',
            'name' => 'Coach Two',
            'email' => 'two@atlas.com',
            'password' => Hash::make('password123'),
            'is_active' => true,
        ]);

        $reassignResponse = $this->withHeader('Authorization', "Bearer {$this->adminToken}")
            ->patchJson("/api/v1/admin/clients/{$clientId}/reassign", [
                'coach_id' => $coach2->id,
            ]);

        $reassignResponse->assertStatus(200)
            ->assertJsonPath('data.coachId', (string) $coach2->id);

        // Delete client
        $deleteResponse = $this->withHeader('Authorization', "Bearer {$this->adminToken}")
            ->deleteJson("/api/v1/admin/clients/{$clientId}");

        $deleteResponse->assertStatus(200);
        $this->assertSoftDeleted('client_profiles', ['id' => $clientId]);
    }

    public function test_admin_payment_recording_credits_client_sessions(): void
    {
        $package = Package::create([
            'gym_id' => $this->gym->id,
            'title' => '10-Session Core',
            'total_sessions' => 10,
            'price' => 800.00,
            'is_active' => true,
        ]);

        $client = ClientProfile::create([
            'gym_id' => $this->gym->id,
            'coach_id' => $this->coach->id,
            'name' => 'Sarah Client',
            'age' => 30,
            'weight_kg' => 65.0,
            'is_active' => true,
            'total_sessions_purchased' => 0,
            'remaining_sessions' => 0,
        ]);

        $response = $this->withHeader('Authorization', "Bearer {$this->adminToken}")
            ->postJson('/api/v1/admin/payments', [
                'client_id' => $client->id,
                'package_id' => $package->id,
                'amount' => 800.00,
                'status' => 'paid',
                'payment_method' => 'Credit Card',
            ]);

        $response->assertStatus(201)
            ->assertJsonPath('success', true);

        $client->refresh();
        $this->assertEquals(10, $client->remaining_sessions);
        $this->assertEquals(10, $client->total_sessions_purchased);
    }
}

