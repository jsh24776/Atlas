<?php

use App\Http\Controllers\Api\V1\Admin\ClientController as AdminClientController;
use App\Http\Controllers\Api\V1\Admin\CoachController as AdminCoachController;
use App\Http\Controllers\Api\V1\Admin\CommissionController as AdminCommissionController;
use App\Http\Controllers\Api\V1\Admin\FinanceController as AdminFinanceController;
use App\Http\Controllers\Api\V1\Admin\OverviewController as AdminOverviewController;
use App\Http\Controllers\Api\V1\Admin\PackageController as AdminPackageController;
use App\Http\Controllers\Api\V1\Admin\ReportController as AdminReportController;
use App\Http\Controllers\Api\V1\Admin\SubscriptionController as AdminSubscriptionController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\Coach\ClientController as CoachClientController;
use App\Http\Controllers\Api\V1\Coach\DashboardController as CoachDashboardController;
use App\Http\Controllers\Api\V1\Coach\EarningsController as CoachEarningsController;
use App\Http\Controllers\Api\V1\Coach\ProfileController as CoachProfileController;
use App\Http\Controllers\Api\V1\Coach\ScheduleController as CoachScheduleController;
use App\Http\Controllers\Api\V1\WorkoutProgramController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    // --- Public Authentication Routes ---
    Route::prefix('auth')->group(function () {
        Route::post('login', [AuthController::class, 'login']);
        Route::post('register', [AuthController::class, 'register']);
    });

    // --- Authenticated Routes ---
    Route::middleware('auth:sanctum')->group(function () {
        Route::prefix('auth')->group(function () {
            Route::post('logout', [AuthController::class, 'logout']);
            Route::get('me', [AuthController::class, 'me']);
            Route::post('change-password', [AuthController::class, 'changePassword']);
        });

        // Subscription endpoints (accessible even if expired so admin can view/renew)
        Route::prefix('admin/subscription')->middleware('role:admin')->group(function () {
            Route::get('/', [AdminSubscriptionController::class, 'show']);
            Route::post('payment', [AdminSubscriptionController::class, 'payment']);
            Route::get('history', [AdminSubscriptionController::class, 'history']);
        });

        // Protected Business Routes (enforcing active subscription / trial)
        Route::middleware('subscription.active')->group(function () {
            // --- Admin Portal Routes ---
            Route::prefix('admin')->middleware('role:admin')->group(function () {
                Route::get('overview', [AdminOverviewController::class, 'index']);

                // Coach Management
                Route::get('coaches', [AdminCoachController::class, 'index']);
                Route::post('coaches', [AdminCoachController::class, 'store']);
                Route::get('coaches/{id}', [AdminCoachController::class, 'show']);
                Route::put('coaches/{id}', [AdminCoachController::class, 'update']);
                Route::patch('coaches/{id}/toggle-active', [AdminCoachController::class, 'toggleActive']);

                // Client Management
                Route::get('clients', [AdminClientController::class, 'index']);
                Route::post('clients', [AdminClientController::class, 'store']);
                Route::get('clients/{id}', [AdminClientController::class, 'show']);
                Route::put('clients/{id}', [AdminClientController::class, 'update']);
                Route::patch('clients/{id}/reassign', [AdminClientController::class, 'reassign']);
                Route::patch('clients/{id}/toggle-active', [AdminClientController::class, 'toggleActive']);
                Route::delete('clients/{id}', [AdminClientController::class, 'destroy']);

                // Package Management
                Route::get('packages', [AdminPackageController::class, 'index']);
                Route::post('packages', [AdminPackageController::class, 'store']);
                Route::patch('packages/{id}/toggle-active', [AdminPackageController::class, 'toggleActive']);

                // Finance & Payments
                Route::get('finance', [AdminFinanceController::class, 'index']);
                Route::post('payments', [AdminFinanceController::class, 'storePayment']);

                // Commissions
                Route::get('commissions', [AdminCommissionController::class, 'index']);
                Route::patch('commissions/{id}/status', [AdminCommissionController::class, 'updateStatus']);
                Route::post('commissions/approve-all', [AdminCommissionController::class, 'approveAll']);

                // Reports
                Route::get('reports', [AdminReportController::class, 'index']);
            });

            // --- Coach Portal Routes ---
            Route::prefix('coach')->middleware('role:coach,admin')->group(function () {
                Route::get('dashboard', [CoachDashboardController::class, 'index']);
                Route::get('clients', [CoachClientController::class, 'index']);
                Route::post('clients/{id}/weight', [CoachClientController::class, 'logWeight']);
                Route::get('schedules', [CoachScheduleController::class, 'index']);
                Route::post('schedules', [CoachScheduleController::class, 'store']);
                Route::patch('schedules/{id}/status', [CoachScheduleController::class, 'updateStatus']);
                Route::post('sessions/{id}/complete', [CoachScheduleController::class, 'complete']);
                Route::get('earnings', [CoachEarningsController::class, 'index']);
                Route::put('profile', [CoachProfileController::class, 'update']);
            });

            // --- Workout Program Templates ---
            Route::middleware('role:coach,admin')->group(function () {
                Route::apiResource('workout-programs', WorkoutProgramController::class);
            });
        });
    });
});
