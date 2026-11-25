<?php

namespace App\Services;

use App\Enums\CommissionStatus;
use App\Enums\PaymentStatus;
use App\Enums\SessionStatus;
use App\Models\ClientProfile;
use App\Models\CoachingSession;
use App\Models\Commission;
use App\Models\Package;
use App\Models\Payment;
use App\Models\User;
use Carbon\Carbon;

class DashboardMetricsService
{
    /**
     * Compute admin overview metrics using optimized SQL aggregates.
     */
    public function getAdminMetrics(int $gymId): array
    {
        $totalClients = ClientProfile::where('gym_id', $gymId)->count();
        $activeClients = ClientProfile::where('gym_id', $gymId)->where('is_active', true)->count();
        $archivedClients = $totalClients - $activeClients;

        $lowSessionClients = ClientProfile::where('gym_id', $gymId)
            ->where('is_active', true)
            ->where('remaining_sessions', '<=', 2)
            ->count();

        $totalCoaches = User::where('gym_id', $gymId)->where('role', 'coach')->count();
        $activeCoaches = User::where('gym_id', $gymId)->where('role', 'coach')->where('is_active', true)->count();
        $archivedCoaches = $totalCoaches - $activeCoaches;

        $totalSessions = CoachingSession::where('gym_id', $gymId)->count();
        $completedSessions = CoachingSession::where('gym_id', $gymId)
            ->where('status', SessionStatus::Completed->value)
            ->count();

        $totalRecordedRevenue = (float) Payment::where('gym_id', $gymId)
            ->where('status', PaymentStatus::Paid->value)
            ->sum('amount');

        $pendingPayments = (float) Payment::where('gym_id', $gymId)
            ->where('status', PaymentStatus::Pending->value)
            ->sum('amount');

        $totalCommissions = (float) Commission::where('gym_id', $gymId)->sum('commission_amount');
        $pendingCommissions = (float) Commission::where('gym_id', $gymId)
            ->where('status', CommissionStatus::Pending->value)
            ->sum('commission_amount');
        $approvedCommissions = (float) Commission::where('gym_id', $gymId)
            ->where('status', CommissionStatus::Approved->value)
            ->sum('commission_amount');
        $paidCommissions = (float) Commission::where('gym_id', $gymId)
            ->where('status', CommissionStatus::Paid->value)
            ->sum('commission_amount');

        $gymRevenueShare = max(0.0, $totalRecordedRevenue - $totalCommissions);
        $activePackages = Package::where('gym_id', $gymId)->where('is_active', true)->count();

        return [
            'total_clients' => $totalClients,
            'active_clients' => $activeClients,
            'archived_clients' => $archivedClients,
            'low_session_clients' => $lowSessionClients,
            'total_coaches' => $totalCoaches,
            'active_coaches' => $activeCoaches,
            'archived_coaches' => $archivedCoaches,
            'total_sessions' => $totalSessions,
            'completed_sessions' => $completedSessions,
            'total_revenue' => $totalRecordedRevenue,
            'pending_payments' => $pendingPayments,
            'total_commissions' => $totalCommissions,
            'pending_commissions' => $pendingCommissions,
            'approved_commissions' => $approvedCommissions,
            'paid_commissions' => $paidCommissions,
            'gym_revenue_share' => $gymRevenueShare,
            'active_packages' => $activePackages,
        ];
    }

    /**
     * Compute coach specific metrics.
     */
    public function getCoachMetrics(User $coach): array
    {
        $now = Carbon::now();
        $todayStr = $now->toDateString();
        $weekStart = $now->copy()->startOfWeek();
        $weekEnd = $now->copy()->endOfWeek();

        $assignedClientsCount = ClientProfile::where('gym_id', $coach->gym_id)
            ->where('coach_id', $coach->id)
            ->where('is_active', true)
            ->count();

        $completedSessionsCount = CoachingSession::where('gym_id', $coach->gym_id)
            ->where('coach_id', $coach->id)
            ->where('status', SessionStatus::Completed->value)
            ->count();

        $todaySessionsCount = CoachingSession::where('gym_id', $coach->gym_id)
            ->where('coach_id', $coach->id)
            ->whereDate('date', $todayStr)
            ->where('status', '!=', SessionStatus::Cancelled->value)
            ->count();

        $weeklySessionsCount = CoachingSession::where('gym_id', $coach->gym_id)
            ->where('coach_id', $coach->id)
            ->whereBetween('date', [$weekStart->toDateString(), $weekEnd->toDateString()])
            ->where('status', '!=', SessionStatus::Cancelled->value)
            ->count();

        $allCoachSessions = CoachingSession::where('gym_id', $coach->gym_id)
            ->where('coach_id', $coach->id)
            ->where('status', '!=', SessionStatus::Cancelled->value)
            ->get();

        $adherenceRate = 0;
        if ($allCoachSessions->isNotEmpty()) {
            $completedInSet = $allCoachSessions->where('status', SessionStatus::Completed->value)->count();
            $adherenceRate = (int) round(($completedInSet / $allCoachSessions->count()) * 100);
        }

        $totalMinutes = CoachingSession::where('gym_id', $coach->gym_id)
            ->where('coach_id', $coach->id)
            ->where('status', SessionStatus::Completed->value)
            ->sum('duration_minutes');
        $totalHours = (int) floor($totalMinutes / 60);

        $totalEarned = (float) Commission::where('gym_id', $coach->gym_id)
            ->where('coach_id', $coach->id)
            ->sum('commission_amount');

        $pendingPayout = (float) Commission::where('gym_id', $coach->gym_id)
            ->where('coach_id', $coach->id)
            ->where('status', CommissionStatus::Pending->value)
            ->sum('commission_amount');

        return [
            'assigned_clients_count' => $assignedClientsCount,
            'completed_sessions_count' => $completedSessionsCount,
            'today_sessions_count' => $todaySessionsCount,
            'weekly_sessions_count' => $weeklySessionsCount,
            'adherence_rate' => $adherenceRate,
            'total_hours_coached' => $totalHours,
            'total_earned' => $totalEarned,
            'pending_payout' => $pendingPayout,
        ];
    }
}

