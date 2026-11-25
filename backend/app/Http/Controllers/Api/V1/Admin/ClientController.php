<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Resources\ClientResource;
use App\Models\AuditLog;
use App\Models\ClientPackage;
use App\Models\ClientProfile;
use App\Models\Package;
use App\Models\User;
use App\Models\WeightLog;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ClientController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = ClientProfile::with(['coach', 'package', 'weightLogs', 'coachingSessions'])
            ->where('gym_id', $request->user()->gym_id);

        if ($request->has('coach_id')) {
            $query->where('coach_id', $request->coach_id);
        }

        if ($request->has('is_active')) {
            $query->where('is_active', filter_var($request->is_active, FILTER_VALIDATE_BOOLEAN));
        }

        $clients = $query->orderBy('id', 'desc')->get();

        return response()->json([
            'success' => true,
            'data' => ClientResource::collection($clients),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['nullable', 'string', 'email', 'max:255'],
            'phone' => ['nullable', 'string', 'max:50'],
            'age' => ['required', 'integer', 'min:1', 'max:120'],
            'weight_kg' => ['required', 'numeric', 'min:20', 'max:500'],
            'level' => ['nullable', 'string', 'max:50'],
            'goal' => ['nullable', 'string', 'max:100'],
            'current_workout_type' => ['nullable', 'string'],
            'restrictions' => ['nullable', 'string'],
            'coach_id' => ['required', 'exists:users,id'],
            'package_id' => ['nullable', 'exists:packages,id'],
            'total_sessions_purchased' => ['nullable', 'integer', 'min:0'],
            'remaining_sessions' => ['nullable', 'integer', 'min:0'],
            'payment_status' => ['nullable', 'string', 'in:paid,pending,partial,refunded'],
        ]);

        $gymId = $request->user()->gym_id;

        // Verify coach belongs to this gym and is active
        $coach = User::where('gym_id', $gymId)
            ->where('id', $validated['coach_id'])
            ->where('role', 'coach')
            ->where('is_active', true)
            ->firstOrFail();

        $client = DB::transaction(function () use ($validated, $gymId, $coach, $request) {
            $packageId = $validated['package_id'] ?? null;
            $package = $packageId ? Package::find($packageId) : null;

            $totalSessions = $validated['total_sessions_purchased'] ?? ($package?->total_sessions ?? 10);
            $remainingSessions = $validated['remaining_sessions'] ?? $totalSessions;

            $client = ClientProfile::create([
                'gym_id' => $gymId,
                'coach_id' => $coach->id,
                'package_id' => $package?->id,
                'name' => trim($validated['name']),
                'email' => isset($validated['email']) ? strtolower(trim($validated['email'])) : null,
                'phone' => $validated['phone'] ?? null,
                'age' => $validated['age'],
                'weight_kg' => $validated['weight_kg'],
                'level' => $validated['level'] ?? 'Intermediate',
                'goal' => $validated['goal'] ?? 'Strength',
                'current_workout_type' => $validated['current_workout_type'] ?? 'push',
                'restrictions' => $validated['restrictions'] ?? null,
                'is_active' => true,
                'total_sessions_purchased' => $totalSessions,
                'remaining_sessions' => $remainingSessions,
                'completed_sessions_count' => 0,
                'payment_status' => $validated['payment_status'] ?? 'paid',
            ]);

            // Record initial weight log
            WeightLog::create([
                'gym_id' => $gymId,
                'client_id' => $client->id,
                'weight_kg' => $client->weight_kg,
                'date' => Carbon::now(),
            ]);

            // If a package was assigned, record ClientPackage purchase
            if ($package) {
                ClientPackage::create([
                    'gym_id' => $gymId,
                    'client_id' => $client->id,
                    'package_id' => $package->id,
                    'coach_id' => $coach->id,
                    'total_sessions' => $package->total_sessions,
                    'remaining_sessions' => $package->total_sessions,
                    'purchase_price' => $package->price,
                    'purchase_date' => Carbon::now()->toDateString(),
                    'payment_status' => $client->payment_status,
                    'status' => 'active',
                ]);
            }

            AuditLog::create([
                'gym_id' => $gymId,
                'user_id' => $request->user()->id,
                'action' => 'client.created',
                'entity_type' => ClientProfile::class,
                'entity_id' => (string) $client->id,
                'payload' => ['name' => $client->name, 'coach_id' => $coach->id],
                'ip_address' => $request->ip(),
            ]);

            return $client->load(['coach', 'package', 'weightLogs', 'coachingSessions']);
        });

        return response()->json([
            'success' => true,
            'message' => 'Client created successfully.',
            'data' => new ClientResource($client),
        ], 201);
    }

    public function show(int $id, Request $request): JsonResponse
    {
        $client = ClientProfile::with(['coach', 'package', 'weightLogs', 'coachingSessions', 'clientPackages'])
            ->where('gym_id', $request->user()->gym_id)
            ->findOrFail($id);

        return response()->json([
            'success' => true,
            'data' => new ClientResource($client),
        ]);
    }

    public function update(int $id, Request $request): JsonResponse
    {
        $client = ClientProfile::where('gym_id', $request->user()->gym_id)->findOrFail($id);

        $validated = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'max:255'],
            'email' => ['nullable', 'string', 'email', 'max:255'],
            'phone' => ['nullable', 'string', 'max:50'],
            'age' => ['sometimes', 'required', 'integer', 'min:1'],
            'weight_kg' => ['sometimes', 'required', 'numeric', 'min:20'],
            'level' => ['nullable', 'string', 'max:50'],
            'goal' => ['nullable', 'string', 'max:100'],
            'current_workout_type' => ['nullable', 'string'],
            'restrictions' => ['nullable', 'string'],
            'payment_status' => ['nullable', 'string', 'in:paid,pending,partial,refunded'],
        ]);

        $oldWeight = $client->weight_kg;

        $client->update($validated);

        if (isset($validated['weight_kg']) && (float) $validated['weight_kg'] !== (float) $oldWeight) {
            WeightLog::create([
                'gym_id' => $client->gym_id,
                'client_id' => $client->id,
                'weight_kg' => $client->weight_kg,
                'date' => Carbon::now(),
            ]);
        }

        return response()->json([
            'success' => true,
            'message' => 'Client updated successfully.',
            'data' => new ClientResource($client->fresh(['coach', 'package', 'weightLogs', 'coachingSessions'])),
        ]);
    }

    public function reassign(int $id, Request $request): JsonResponse
    {
        $client = ClientProfile::where('gym_id', $request->user()->gym_id)->findOrFail($id);

        $validated = $request->validate([
            'coach_id' => ['required', 'exists:users,id'],
        ]);

        $newCoach = User::where('gym_id', $request->user()->gym_id)
            ->where('id', $validated['coach_id'])
            ->where('role', 'coach')
            ->where('is_active', true)
            ->firstOrFail();

        $client->coach_id = $newCoach->id;
        $client->save();

        return response()->json([
            'success' => true,
            'message' => "Client successfully reassigned to {$newCoach->name}.",
            'data' => new ClientResource($client->fresh(['coach', 'package', 'weightLogs', 'coachingSessions'])),
        ]);
    }

    public function toggleActive(int $id, Request $request): JsonResponse
    {
        $client = ClientProfile::where('gym_id', $request->user()->gym_id)->findOrFail($id);

        $client->is_active = ! $client->is_active;
        $client->save();

        return response()->json([
            'success' => true,
            'message' => $client->is_active ? 'Client activated.' : 'Client archived.',
            'data' => new ClientResource($client->load(['coach', 'package', 'weightLogs', 'coachingSessions'])),
        ]);
    }

    public function destroy(int $id, Request $request): JsonResponse
    {
        $client = ClientProfile::where('gym_id', $request->user()->gym_id)->findOrFail($id);

        $client->delete(); // Soft delete preserves financial records

        return response()->json([
            'success' => true,
            'message' => 'Client deleted successfully.',
        ]);
    }
}

