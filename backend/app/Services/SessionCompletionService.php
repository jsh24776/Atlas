<?php

namespace App\Services;

use App\Enums\CommissionStatus;
use App\Enums\CommissionType;
use App\Enums\SessionStatus;
use App\Models\AuditLog;
use App\Models\ClientProfile;
use App\Models\CoachingSession;
use App\Models\Commission;
use App\Models\User;
use Carbon\Carbon;
use Exception;
use Illuminate\Support\Facades\DB;

class SessionCompletionService
{
    /**
     * Completes a coaching session atomically, deducts 1 session from client,
     * generates coach commission, and records an audit log.
     *
     * @throws Exception
     */
    public function complete(int $sessionId, User $coach): array
    {
        return DB::transaction(function () use ($sessionId, $coach) {
            // Lock session row for update to prevent concurrent race conditions
            $session = CoachingSession::where('id', $sessionId)
                ->where('gym_id', $coach->gym_id)
                ->lockForUpdate()
                ->first();

            if (! $session) {
                throw new Exception('Training session not found or does not belong to this gym.');
            }

            // Coach authorization check: coach can only complete their own session (unless gym admin)
            if (! $coach->isAdmin() && $session->coach_id !== $coach->id) {
                throw new Exception('You are not authorized to complete another coach\'s session.');
            }

            // Idempotency check: verify session has not already been completed
            if ($session->status === SessionStatus::Completed->value) {
                throw new Exception('This coaching session has already been completed.');
            }

            if ($session->status === SessionStatus::Cancelled->value) {
                throw new Exception('Cannot complete a cancelled session.');
            }

            // Lock client row for update
            $client = ClientProfile::where('id', $session->client_id)
                ->where('gym_id', $coach->gym_id)
                ->lockForUpdate()
                ->first();

            if (! $client) {
                throw new Exception('Assigned client not found.');
            }

            if (! $client->is_active) {
                throw new Exception('Cannot complete session for an inactive client.');
            }

            if ($client->remaining_sessions <= 0) {
                throw new Exception('Client has insufficient remaining sessions in their active package.');
            }

            // 1. Deduct exactly one session
            $client->remaining_sessions -= 1;
            $client->completed_sessions_count += 1;
            $client->save();

            // 2. Mark session completed
            $now = Carbon::now();
            $session->status = SessionStatus::Completed->value;
            $session->completed_at = $now;
            $session->save();

            // 3. Calculate and generate Coach Commission
            $sessionCoach = User::with('coachProfile')->find($session->coach_id);
            $commissionRate = 0.40;
            $commissionType = CommissionType::Percentage->value;

            if ($sessionCoach && $sessionCoach->coachProfile) {
                $commissionRate = (float) $sessionCoach->coachProfile->commission_rate;
                $commissionType = $sessionCoach->coachProfile->commission_type;
            }

            $sessionRevenue = (float) $session->session_value;
            if ($commissionType === CommissionType::FixedPerSession->value) {
                $commissionAmount = $commissionRate;
            } else {
                $commissionAmount = round($sessionRevenue * $commissionRate, 2);
            }

            $commission = Commission::create([
                'gym_id' => $session->gym_id,
                'coach_id' => $session->coach_id,
                'coaching_session_id' => $session->id,
                'client_id' => $client->id,
                'session_revenue' => $sessionRevenue,
                'commission_amount' => $commissionAmount,
                'status' => CommissionStatus::Pending->value,
            ]);

            // 4. Record operation in audit log
            AuditLog::create([
                'gym_id' => $session->gym_id,
                'user_id' => $coach->id,
                'action' => 'session.completed',
                'entity_type' => CoachingSession::class,
                'entity_id' => (string) $session->id,
                'payload' => [
                    'session_id' => $session->id,
                    'client_id' => $client->id,
                    'coach_id' => $session->coach_id,
                    'deducted_session' => 1,
                    'client_remaining_sessions' => $client->remaining_sessions,
                    'commission_id' => $commission->id,
                    'commission_amount' => $commissionAmount,
                ],
                'ip_address' => request()->ip(),
            ]);

            return [
                'session' => $session->fresh(['client', 'coach', 'exercises']),
                'client' => $client->fresh(),
                'commission' => $commission,
            ];
        });
    }
}

