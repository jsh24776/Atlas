<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('gym_subscriptions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('gym_id')->constrained('gyms')->cascadeOnDelete();
            $table->string('plan_id')->default('monthly_standard');
            $table->string('status')->default('free_trial'); // free_trial, active, payment_pending, expired, cancelled
            $table->dateTime('trial_start_date');
            $table->dateTime('trial_end_date');
            $table->dateTime('start_date')->nullable();
            $table->dateTime('end_date')->nullable();
            $table->dateTime('next_billing_date')->nullable();
            $table->timestamps();

            $table->index(['gym_id', 'status']);
        });

        Schema::create('subscription_payments', function (Blueprint $table) {
            $table->id();
            $table->foreignId('gym_id')->constrained('gyms')->cascadeOnDelete();
            $table->string('subscription_id');
            $table->string('plan_id');
            $table->decimal('amount', 10, 2);
            $table->string('payment_method'); // bankTransfer, creditCard
            $table->string('payment_status'); // pending, successful, failed, cancelled
            $table->string('reference_number')->unique();
            $table->string('bank_reference')->nullable();
            $table->string('proof_path')->nullable();
            $table->timestamps();

            $table->index(['gym_id', 'payment_status']);
        });

        Schema::create('audit_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('gym_id')->nullable()->constrained('gyms')->nullOnDelete();
            $table->foreignId('user_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('action');
            $table->string('entity_type');
            $table->string('entity_id');
            $table->json('payload')->nullable();
            $table->string('ip_address')->nullable();
            $table->timestamps();

            $table->index(['gym_id', 'action']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('audit_logs');
        Schema::dropIfExists('subscription_payments');
        Schema::dropIfExists('gym_subscriptions');
    }
};

