<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\CommissionType;
use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Http\Resources\CoachResource;
use App\Models\CoachProfile;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class CoachController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $coaches = User::with('coachProfile')
            ->where('gym_id', $request->user()->gym_id)
            ->where('role', UserRole::Coach->value)
            ->orderBy('id', 'desc')
            ->get();

        return response()->json([
            'success' => true,
            'data' => CoachResource::collection($coaches),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'string', 'email', 'max:255', 'unique:users,email'],
            'phone' => ['nullable', 'string', 'max:50'],
            'specialty' => ['nullable', 'string', 'max:255'],
            'avatar_url' => ['nullable', 'string', 'max:500'],
            'commission_type' => ['nullable', 'string', 'in:percentage,fixedPerSession'],
            'commission_rate' => ['nullable', 'numeric', 'min:0'],
            'temporary_password' => ['required', 'string', 'min:8'],
        ]);

        $gymId = $request->user()->gym_id;

        $coach = DB::transaction(function () use ($validated, $gymId) {
            $user = User::create([
                'gym_id' => $gymId,
                'role' => UserRole::Coach->value,
                'name' => trim($validated['name']),
                'email' => strtolower(trim($validated['email'])),
                'phone' => $validated['phone'] ?? '',
                'avatar_url' => $validated['avatar_url'] ?? null,
                'is_active' => true,
                'password_change_required' => true,
                'password' => Hash::make($validated['temporary_password']),
            ]);

            CoachProfile::create([
                'user_id' => $user->id,
                'gym_id' => $gymId,
                'specialty' => $validated['specialty'] ?? 'Strength & Conditioning',
                'commission_type' => $validated['commission_type'] ?? CommissionType::Percentage->value,
                'commission_rate' => $validated['commission_rate'] ?? 0.40,
                'joined_date' => Carbon::now()->toDateString(),
                'certifications' => ['NSCA-CSCS', 'CPR/AED Pro'],
            ]);

            return $user->load('coachProfile');
        });

        return response()->json([
            'success' => true,
            'message' => 'Coach registered successfully with temporary password.',
            'data' => new CoachResource($coach),
        ], 201);
    }

    public function show(int $id, Request $request): JsonResponse
    {
        $coach = User::with('coachProfile', 'assignedClients')
            ->where('gym_id', $request->user()->gym_id)
            ->where('role', UserRole::Coach->value)
            ->findOrFail($id);

        return response()->json([
            'success' => true,
            'data' => new CoachResource($coach),
        ]);
    }

    public function update(int $id, Request $request): JsonResponse
    {
        $coach = User::with('coachProfile')
            ->where('gym_id', $request->user()->gym_id)
            ->where('role', UserRole::Coach->value)
            ->findOrFail($id);

        $validated = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'max:255'],
            'phone' => ['nullable', 'string', 'max:50'],
            'specialty' => ['nullable', 'string', 'max:255'],
            'avatar_url' => ['nullable', 'string', 'max:500'],
            'commission_type' => ['nullable', 'string', 'in:percentage,fixedPerSession'],
            'commission_rate' => ['nullable', 'numeric', 'min:0'],
        ]);

        DB::transaction(function () use ($coach, $validated) {
            $coach->update(array_filter([
                'name' => $validated['name'] ?? null,
                'phone' => $validated['phone'] ?? null,
                'avatar_url' => array_key_exists('avatar_url', $validated) ? $validated['avatar_url'] : null,
            ], fn ($v) => $v !== null));

            if ($coach->coachProfile) {
                $coach->coachProfile->update(array_filter([
                    'specialty' => $validated['specialty'] ?? null,
                    'commission_type' => $validated['commission_type'] ?? null,
                    'commission_rate' => $validated['commission_rate'] ?? null,
                ], fn ($v) => $v !== null));
            }
        });

        return response()->json([
            'success' => true,
            'message' => 'Coach updated successfully.',
            'data' => new CoachResource($coach->fresh('coachProfile')),
        ]);
    }

    public function toggleActive(int $id, Request $request): JsonResponse
    {
        $coach = User::where('gym_id', $request->user()->gym_id)
            ->where('role', UserRole::Coach->value)
            ->findOrFail($id);

        $coach->is_active = ! $coach->is_active;
        $coach->save();

        return response()->json([
            'success' => true,
            'message' => $coach->is_active ? 'Coach activated.' : 'Coach archived.',
            'data' => new CoachResource($coach->load('coachProfile')),
        ]);
    }
}

