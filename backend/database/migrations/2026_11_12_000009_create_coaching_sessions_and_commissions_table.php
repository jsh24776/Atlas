<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('coaching_sessions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('gym_id')->constrained('gyms')->cascadeOnDelete();
            $table->foreignId('client_id')->constrained('client_profiles')->cascadeOnDelete();
            $table->foreignId('coach_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('workout_program_id')->nullable()->constrained('workout_programs')->nullOnDelete();
            $table->string('workout_type')->default('push');
            $table->string('workout_program_title')->nullable();
            $table->date('date');
            $table->string('start_time')->default('07:00');
            $table->integer('duration_minutes')->default(50);
            $table->string('status')->default('pending'); // pending, inProgress, completed, cancelled
            $table->string('location')->default('Bay 1');
            $table->text('notes')->nullable();
            $table->decimal('session_value', 10, 2)->default(85.00);
            $table->dateTime('completed_at')->nullable();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['gym_id', 'coach_id', 'date', 'status']);
            $table->index(['gym_id', 'client_id', 'date']);
        });

        Schema::create('coaching_session_exercises', function (Blueprint $table) {
            $table->id();
            $table->foreignId('coaching_session_id')->constrained('coaching_sessions')->cascadeOnDelete();
            $table->string('name');
            $table->string('muscle_group')->default('Push');
            $table->integer('target_sets')->default(3);
            $table->string('target_reps')->default('8-12');
            $table->decimal('target_weight_kg', 6, 2)->default(80.00);
            $table->integer('rest_seconds')->default(120);
            $table->integer('completed_sets')->default(0);
            $table->timestamps();
        });

        Schema::create('commissions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('gym_id')->constrained('gyms')->cascadeOnDelete();
            $table->foreignId('coach_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('coaching_session_id')->unique()->constrained('coaching_sessions')->cascadeOnDelete();
            $table->foreignId('client_id')->constrained('client_profiles')->cascadeOnDelete();
            $table->decimal('session_revenue', 10, 2)->default(85.00);
            $table->decimal('commission_amount', 10, 2)->default(34.00);
            $table->string('status')->default('pending'); // pending, approved, paid
            $table->dateTime('paid_at')->nullable();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['gym_id', 'coach_id', 'status']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('commissions');
        Schema::dropIfExists('coaching_session_exercises');
        Schema::dropIfExists('coaching_sessions');
    }
};

