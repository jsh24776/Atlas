<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('payments', function (Blueprint $table) {
            $table->id();
            $table->foreignId('gym_id')->constrained('gyms')->cascadeOnDelete();
            $table->foreignId('client_id')->constrained('client_profiles')->cascadeOnDelete();
            $table->foreignId('package_id')->nullable()->constrained('packages')->nullOnDelete();
            $table->decimal('amount', 10, 2);
            $table->string('status')->default('paid'); // paid, pending, partial, refunded
            $table->dateTime('date');
            $table->string('payment_method')->default('Credit Card');
            $table->string('reference_number')->nullable();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['gym_id', 'status', 'date']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('payments');
    }
};

