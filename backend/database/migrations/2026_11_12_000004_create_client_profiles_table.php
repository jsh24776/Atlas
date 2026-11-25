<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('client_profiles', function (Blueprint $table) {
            $table->id();
            $table->foreignId('gym_id')->constrained('gyms')->cascadeOnDelete();
            $table->foreignId('coach_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('package_id')->nullable()->constrained('packages')->nullOnDelete();
            $table->string('name');
            $table->string('email')->nullable();
            $table->string('phone')->nullable();
            $table->integer('age')->default(25);
            $table->decimal('weight_kg', 6, 2)->default(70.00);
            $table->string('level')->default('Intermediate'); // Beginner, Intermediate, Advanced, Elite
            $table->string('goal')->default('Strength');
            $table->string('current_workout_type')->default('push'); // push, pull, legs, upper, lower, fullBody, cardio, rest
            $table->text('restrictions')->nullable();
            $table->boolean('is_active')->default(true);
            $table->integer('total_sessions_purchased')->default(0);
            $table->integer('remaining_sessions')->default(0);
            $table->integer('completed_sessions_count')->default(0);
            $table->string('payment_status')->default('paid'); // paid, pending, partial, refunded
            $table->timestamps();
            $table->softDeletes();

            $table->index(['gym_id', 'coach_id', 'is_active']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('client_profiles');
    }
};

