<?php

namespace Database\Seeders;

use App\Enums\CommissionType;
use App\Enums\SubscriptionStatus;
use App\Enums\UserRole;
use App\Models\CoachProfile;
use App\Models\Gym;
use App\Models\Package;
use App\Models\User;
use App\Models\WorkoutExercise;
use App\Models\WorkoutProgram;
use Carbon\Carbon;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $now = Carbon::now();

        // 1. Create Default Demo Gym
        $gym = Gym::updateOrCreate(
            ['slug' => 'demo_gym'],
            [
                'name' => 'Atlas Performance Gym',
                'email' => 'admin@atlas-gym.com',
                'contact_number' => '+1 (415) 800-2850',
                'address' => '742 Evergreen Terrace, San Francisco, CA',
                'gym_type' => 'Performance Facility',
                'subscription_status' => SubscriptionStatus::FreeTrial->value,
                'trial_start_date' => $now,
                'trial_end_date' => $now->copy()->addDays(7),
            ]
        );

        // 2. Create Admin Account
        $admin = User::updateOrCreate(
            ['email' => 'admin@atlas-gym.com'],
            [
                'gym_id' => $gym->id,
                'role' => UserRole::Admin->value,
                'name' => 'Alexander Vance (Admin)',
                'username' => 'alex_admin',
                'phone' => '+1 (415) 890-4412',
                'is_active' => true,
                'password_change_required' => false,
                'password' => Hash::make('admin123'),
            ]
        );

        $gym->update(['owner_id' => $admin->id]);

        // 3. Create Default Coaches
        $coachesData = [
            [
                'email' => 'coach@atlas-gym.com',
                'password' => 'coach123',
                'name' => 'Alexander Vance',
                'phone' => '+1 (415) 890-4412',
                'specialty' => 'Head Strength & Biomechanics',
                'avatar_url' => 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&q=80',
                'is_active' => true,
                'commission_type' => CommissionType::Percentage->value,
                'commission_rate' => 0.40,
                'joined_date' => '2023-01-15',
                'certifications' => ['NSCA-CSCS', 'USAW Level 2', 'CPR/AED Pro'],
            ],
            [
                'email' => 'elena@atlas-performance.com',
                'password' => 'coach123',
                'name' => 'Elena Rostova',
                'phone' => '+1 (415) 554-1882',
                'specialty' => 'Olympic Weightlifting & Mobility',
                'avatar_url' => 'https://images.unsplash.com/photo-1517841905240-472988babdf9?auto=format&fit=crop&w=400&q=80',
                'is_active' => true,
                'commission_type' => CommissionType::Percentage->value,
                'commission_rate' => 0.45,
                'joined_date' => '2023-04-10',
                'certifications' => ['USAW Senior Coach', 'FRC Mobility Spec'],
            ],
            [
                'email' => 'marcus.h@atlas-performance.com',
                'password' => 'coach123',
                'name' => 'Marcus Hayes',
                'phone' => '+1 (415) 762-1109',
                'specialty' => 'Powerlifting & Axial Strength',
                'avatar_url' => 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=400&q=80',
                'is_active' => true,
                'commission_type' => CommissionType::FixedPerSession->value,
                'commission_rate' => 500.00,
                'joined_date' => '2023-08-20',
                'certifications' => ['USAPL Senior Referee', 'CSCS'],
            ],
            [
                'email' => 'maya@atlas-performance.com',
                'password' => 'coach123',
                'name' => 'Maya Lin',
                'phone' => '+1 (415) 302-8819',
                'specialty' => 'HYROX & Metabolic Conditioning',
                'avatar_url' => 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=400&q=80',
                'is_active' => false,
                'commission_type' => CommissionType::Percentage->value,
                'commission_rate' => 0.38,
                'joined_date' => '2022-11-01',
                'certifications' => ['CrossFit L3', 'Precision Nutrition'],
            ],
        ];

        foreach ($coachesData as $data) {
            $user = User::updateOrCreate(
                ['email' => $data['email']],
                [
                    'gym_id' => $gym->id,
                    'role' => UserRole::Coach->value,
                    'name' => $data['name'],
                    'phone' => $data['phone'],
                    'avatar_url' => $data['avatar_url'],
                    'is_active' => $data['is_active'],
                    'password_change_required' => false,
                    'password' => Hash::make($data['password']),
                ]
            );

            CoachProfile::updateOrCreate(
                ['user_id' => $user->id],
                [
                    'gym_id' => $gym->id,
                    'specialty' => $data['specialty'],
                    'commission_type' => $data['commission_type'],
                    'commission_rate' => $data['commission_rate'],
                    'joined_date' => $data['joined_date'],
                    'certifications' => $data['certifications'],
                ]
            );
        }

        // 4. Create Standard Packages
        $packages = [
            [
                'title' => '5-Session Starter Pack',
                'total_sessions' => 5,
                'price' => 450.00,
                'description' => 'Introductory 1-on-1 assessment, movement screen and foundational programming.',
                'is_active' => true,
            ],
            [
                'title' => '10-Session Core Pack',
                'total_sessions' => 10,
                'price' => 800.00,
                'description' => 'Dedicated periodized training block with weekly biofeedback reviews.',
                'is_active' => true,
            ],
            [
                'title' => '15-Session Pro Pack',
                'total_sessions' => 15,
                'price' => 1125.00,
                'description' => 'Comprehensive strength & performance peak protocol with load management.',
                'is_active' => true,
            ],
            [
                'title' => '20-Session Elite Pack',
                'total_sessions' => 20,
                'price' => 1400.00,
                'description' => 'Full competitive preparation and dedicated biomechanics coaching.',
                'is_active' => true,
            ],
        ];

        foreach ($packages as $pkg) {
            Package::updateOrCreate(
                ['gym_id' => $gym->id, 'title' => $pkg['title']],
                $pkg
            );
        }

        // 5. Create Workout Programs & Exercises
        $programs = [
            [
                'title' => 'Push Day',
                'focus' => 'push',
                'difficulty' => 'Intermediate',
                'duration_minutes' => 50,
                'description' => 'Upper body chest, anterior delts, and triceps focus.',
                'exercises' => [
                    ['name' => 'Barbell Bench Press', 'muscle_group' => 'Chest', 'target_sets' => 4, 'target_reps' => '8-10', 'target_weight_kg' => 85, 'rest_seconds' => 120],
                    ['name' => 'Incline Dumbbell Press', 'muscle_group' => 'Upper Chest', 'target_sets' => 3, 'target_reps' => '10-12', 'target_weight_kg' => 32, 'rest_seconds' => 90],
                    ['name' => 'Overhead Barbell Press', 'muscle_group' => 'Shoulders', 'target_sets' => 3, 'target_reps' => '8', 'target_weight_kg' => 50, 'rest_seconds' => 120],
                    ['name' => 'Cable Tricep Pushdown', 'muscle_group' => 'Triceps', 'target_sets' => 3, 'target_reps' => '12-15', 'target_weight_kg' => 30, 'rest_seconds' => 60],
                ],
            ],
            [
                'title' => 'Pull Day',
                'focus' => 'pull',
                'difficulty' => 'Advanced',
                'duration_minutes' => 55,
                'description' => 'Lat width, upper back thickness, and bicep volume.',
                'exercises' => [
                    ['name' => 'Deadlift', 'muscle_group' => 'Posterior Chain', 'target_sets' => 4, 'target_reps' => '5', 'target_weight_kg' => 140, 'rest_seconds' => 180],
                    ['name' => 'Chest-Supported Row', 'muscle_group' => 'Upper Back', 'target_sets' => 3, 'target_reps' => '10-12', 'target_weight_kg' => 70, 'rest_seconds' => 90],
                    ['name' => 'Lat Pulldown', 'muscle_group' => 'Lats', 'target_sets' => 3, 'target_reps' => '10-12', 'target_weight_kg' => 65, 'rest_seconds' => 90],
                    ['name' => 'Incline Dumbbell Curl', 'muscle_group' => 'Biceps', 'target_sets' => 3, 'target_reps' => '12', 'target_weight_kg' => 14, 'rest_seconds' => 60],
                ],
            ],
            [
                'title' => 'Leg Day',
                'focus' => 'legs',
                'difficulty' => 'Intermediate',
                'duration_minutes' => 50,
                'description' => 'Squat pattern, hinge progression, and calf stability.',
                'exercises' => [
                    ['name' => 'Barbell Back Squat', 'muscle_group' => 'Quadriceps', 'target_sets' => 4, 'target_reps' => '6-8', 'target_weight_kg' => 110, 'rest_seconds' => 150],
                    ['name' => 'Romanian Deadlift', 'muscle_group' => 'Hamstrings', 'target_sets' => 3, 'target_reps' => '10', 'target_weight_kg' => 90, 'rest_seconds' => 120],
                    ['name' => 'Bulgarian Split Squat', 'muscle_group' => 'Glutes', 'target_sets' => 3, 'target_reps' => '10/leg', 'target_weight_kg' => 20, 'rest_seconds' => 90],
                    ['name' => 'Standing Calf Raise', 'muscle_group' => 'Calves', 'target_sets' => 4, 'target_reps' => '15', 'target_weight_kg' => 80, 'rest_seconds' => 60],
                ],
            ],
        ];

        foreach ($programs as $progData) {
            $exercises = $progData['exercises'];
            unset($progData['exercises']);
            $progData['gym_id'] = $gym->id;
            $progData['created_by_user_id'] = $admin->id;

            $program = WorkoutProgram::updateOrCreate(
                ['gym_id' => $gym->id, 'title' => $progData['title']],
                $progData
            );

            foreach ($exercises as $index => $ex) {
                $ex['workout_program_id'] = $program->id;
                $ex['order_index'] = $index;
                WorkoutExercise::updateOrCreate(
                    ['workout_program_id' => $program->id, 'name' => $ex['name']],
                    $ex
                );
            }
        }
    }
}
