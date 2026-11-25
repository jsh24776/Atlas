<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('workout_programs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('gym_id')->constrained('gyms')->cascadeOnDelete();
            $table->foreignId('created_by_user_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('title');
            $table->text('description')->nullable();
            $table->string('focus')->default('push'); // push, pull, legs, upper, lower, fullBody, cardio, rest, custom
            $table->integer('duration_minutes')->default(50);
            $table->string('difficulty')->default('Intermediate'); // Beginner, Intermediate, Advanced, Elite
            $table->timestamps();
            $table->softDeletes();

            $table->index(['gym_id']);
        });

        Schema::create('workout_exercises', function (Blueprint $table) {
            $table->id();
            $table->foreignId('workout_program_id')->constrained('workout_programs')->cascadeOnDelete();
            $table->string('name');
            $table->string('muscle_group')->default('Full Body');
            $table->integer('target_sets')->default(3);
            $table->string('target_reps')->default('8-12');
            $table->decimal('target_weight_kg', 6, 2)->default(80.00);
            $table->integer('rest_seconds')->default(120);
            $table->integer('order_index')->default(0);
            $table->text('instructions')->nullable();
            $table->text('notes')->nullable();
            $table->timestamps();

            $table->index(['workout_program_id', 'order_index']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('workout_exercises');
        Schema::dropIfExists('workout_programs');
    }
};

