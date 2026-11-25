<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('client_packages', function (Blueprint $table) {
            $table->id();
            $table->foreignId('gym_id')->constrained('gyms')->cascadeOnDelete();
            $table->foreignId('client_id')->constrained('client_profiles')->cascadeOnDelete();
            $table->foreignId('package_id')->constrained('packages')->cascadeOnDelete();
            $table->foreignId('coach_id')->nullable()->constrained('users')->nullOnDelete();
            $table->integer('total_sessions')->default(10);
            $table->integer('remaining_sessions')->default(10);
            $table->decimal('purchase_price', 10, 2)->default(800.00);
            $table->date('purchase_date');
            $table->date('expiration_date')->nullable();
            $table->string('payment_status')->default('paid');
            $table->string('status')->default('active'); // pending_payment, active, completed, expired, cancelled
            $table->timestamps();
            $table->softDeletes();

            $table->index(['gym_id', 'client_id', 'status']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('client_packages');
    }
};

