<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('coach_profiles', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained('users')->cascadeOnDelete();
            $table->foreignId('gym_id')->constrained('gyms')->cascadeOnDelete();
            $table->string('specialty')->default('Strength & Conditioning');
            $table->string('commission_type')->default('percentage'); // percentage, fixed_per_session
            $table->decimal('commission_rate', 10, 2)->default(0.40);
            $table->date('joined_date')->nullable();
            $table->json('certifications')->nullable();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['gym_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('coach_profiles');
    }
};

