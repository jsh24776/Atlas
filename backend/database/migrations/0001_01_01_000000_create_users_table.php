<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('gyms', function (Blueprint $table) {
            $table->id();
            $table->string('slug')->unique(); // e.g. 'demo_gym' or 'gym_1731400000'
            $table->string('name');
            $table->string('email');
            $table->string('contact_number')->nullable();
            $table->string('address')->nullable();
            $table->string('gym_type')->nullable();
            $table->string('logo_path')->nullable();
            $table->string('subscription_status')->default('free_trial'); // free_trial, active, payment_pending, expired, cancelled
            $table->string('subscription_id')->nullable();
            $table->string('subscription_plan_id')->nullable();
            $table->dateTime('trial_start_date');
            $table->dateTime('trial_end_date');
            $table->dateTime('subscription_start_date')->nullable();
            $table->dateTime('next_billing_date')->nullable();
            $table->dateTime('expiration_date')->nullable();
            $table->unsignedBigInteger('owner_id')->nullable();
            $table->timestamps();
            $table->softDeletes();
        });

        Schema::create('users', function (Blueprint $table) {
            $table->id();
            $table->foreignId('gym_id')->constrained('gyms')->cascadeOnDelete();
            $table->string('role')->default('coach'); // admin, coach, client
            $table->string('name');
            $table->string('email')->unique();
            $table->string('username')->nullable();
            $table->string('phone')->nullable();
            $table->string('avatar_url')->nullable();
            $table->boolean('is_active')->default(true);
            $table->boolean('password_change_required')->default(false);
            $table->timestamp('email_verified_at')->nullable();
            $table->string('password');
            $table->rememberToken();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['gym_id', 'role', 'is_active']);
        });

        Schema::create('password_reset_tokens', function (Blueprint $table) {
            $table->string('email')->primary();
            $table->string('token');
            $table->timestamp('created_at')->nullable();
        });

        Schema::create('sessions', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->foreignId('user_id')->nullable()->index();
            $table->string('ip_address', 45)->nullable();
            $table->text('user_agent')->nullable();
            $table->longText('payload');
            $table->integer('last_activity')->index();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('sessions');
        Schema::dropIfExists('password_reset_tokens');
        Schema::dropIfExists('users');
        Schema::dropIfExists('gyms');
    }
};
