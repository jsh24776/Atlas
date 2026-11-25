<?php

namespace Tests\Feature;

use App\Models\ClientProfile;
use App\Models\CoachProfile;
use App\Models\Gym;
use App\Models\Package;
use App\Models\User;
use App\Models\WorkoutExercise;
use App\Models\WorkoutProgram;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class CoachOperationsTest extends TestCase
{
    use RefreshDatabase;

    private Gym $gym;
    private User $coach;
    private string $coachToken;
    private ClientProfile $client;
    private WorkoutProgram $workout;

    protected function setUp(): void
    {
        parent::setUp();

        $this->gym = Gym::create([
            'slug' => 'test_gym',
            'name' => 'Atlas Test Gym',
            'email' => 'coach@atlas.com',
            'subscription_status' => 'active',
            'trial_start_date' => Carbon::now()->subDays(1),
            'trial_end_date' => Carbon::now()->addDays(6),
            'expiration_date' => Carbon::now()->addMonth(),
        ]);

        $this->coach = User::create([
            'gym_id' => $this->gym->id,
            'role' => 'coach',
            'name' => 'Alexander Vance',
            'email' => 'alex@atlas.com',
            'password' => Hash::make('password123'),
            'is_active' => true,
        ]);

        CoachProfile::create([
            'user_id' => $this->coach->id,
            'gym_id' => $this->gym->id,
            'specialty' => 'Biomechanics',
            'commission_type' => 'percentage',
            'commission_rate' => 0.40,
        ]);

        $this->coachToken = $this->coach->createToken('test')->plainTextToken;

        $package = Package::create([
            'gym_id' => $this->gym->id,
            'title' => '10-Session Core',
            'total_sessions' => 10,
            'price' => 800.00,
            'is_active' => true,
        ]);

        $this->client = ClientProfile::create([
            'gym_id' => $this->gym->id,
            'coach_id' => $this->coach->id,
            'package_id' => $package->id,
            'name' => 'Jordan Hayes',
            'age' => 29,
            'weight_kg' => 76.0,
            'is_active' => true,
            'total_sessions_purchased' => 10,
            'remaining_sessions' => 5,
            'completed_sessions_count' => 5,
        ]);

        $this->workout = WorkoutProgram::create([
            'gym_id' => $this->gym->id,
            'created_by_user_id' => $this->coach->id,
            'title' => 'Push Day',
            'focus' => 'push',
            'difficulty' => 'Intermediate',
            'duration_minutes' => 50,
        ]);

        WorkoutExercise::create([
            'workout_program_id' => $this->workout->id,
            'name' => 'Barbell Bench Press',
            'muscle_group' => 'Chest',
            'target_sets' => 4,
            'target_reps' => '10',
            'target_weight_kg' => 80,
            'rest_seconds' => 120,
        ]);
    }

    public function test_coach_can_create_schedule(): void
    {
        $response = $this->withHeader('Authorization', "Bearer {$this->coachToken}")
            ->postJson('/api/v1/coach/schedules', [
                'client_id' => $this->client->id,
                'workout_program_id' => $this->workout->id,
                'date' => Carbon::now()->addDay()->toDateString(),
                'start_time' => '09:30',
                'duration_minutes' => 50,
                'location' => 'Bay 1',
            ]);

        $response->assertStatus(201)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.clientName', 'Jordan Hayes')
            ->assertJsonPath('data.workoutProgramTitle', 'Push Day');
    }

    public function test_coach_session_completion_deducts_session_and_creates_commission(): void
    {
        // 1. Create a scheduled session
        $scheduleResponse = $this->withHeader('Authorization', "Bearer {$this->coachToken}")
            ->postJson('/api/v1/coach/schedules', [
                'client_id' => $this->client->id,
                'workout_program_id' => $this->workout->id,
                'date' => Carbon::now()->toDateString(),
                'start_time' => '10:00',
            ]);

        $sessionId = $scheduleResponse->json('data.id');
        $this->assertEquals(5, $this->client->fresh()->remaining_sessions);

        // 2. Complete the session
        $completeResponse = $this->withHeader('Authorization', "Bearer {$this->coachToken}")
            ->postJson("/api/v1/coach/sessions/{$sessionId}/complete");

        $completeResponse->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.remainingSessions', 4)
            ->assertJsonPath('data.commissionAmount', 34.0); // 40% of 85.00

        // 3. Verify client record in database
        $this->client->refresh();
        $this->assertEquals(4, $this->client->remaining_sessions);
        $this->assertEquals(6, $this->client->completed_sessions_count);

        // 4. Verify commission record created
        $this->assertDatabaseHas('commissions', [
            'coach_id' => $this->coach->id,
            'coaching_session_id' => $sessionId,
            'client_id' => $this->client->id,
            'commission_amount' => 34.00,
            'status' => 'pending',
        ]);

        // 5. Test idempotency: attempting to complete again MUST fail
        $duplicateResponse = $this->withHeader('Authorization', "Bearer {$this->coachToken}")
            ->postJson("/api/v1/coach/sessions/{$sessionId}/complete");

        $duplicateResponse->assertStatus(422)
            ->assertJsonPath('success', false);

        // Remaining sessions must still be 4, NOT 3!
        $this->assertEquals(4, $this->client->fresh()->remaining_sessions);
    }

    public function test_session_completion_fails_if_client_has_zero_sessions(): void
    {
        $this->client->update(['remaining_sessions' => 0]);

        $scheduleResponse = $this->withHeader('Authorization', "Bearer {$this->coachToken}")
            ->postJson('/api/v1/coach/schedules', [
                'client_id' => $this->client->id,
                'workout_program_id' => $this->workout->id,
                'date' => Carbon::now()->toDateString(),
                'start_time' => '11:00',
            ]);

        $sessionId = $scheduleResponse->json('data.id');

        $completeResponse = $this->withHeader('Authorization', "Bearer {$this->coachToken}")
            ->postJson("/api/v1/coach/sessions/{$sessionId}/complete");

        $completeResponse->assertStatus(422)
            ->assertJsonPath('success', false);
    }
}

