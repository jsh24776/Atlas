<?php

namespace App\Http\Controllers\Api\V1\Coach;

use App\Http\Controllers\Controller;
use App\Http\Resources\ClientResource;
use App\Models\ClientProfile;
use App\Models\WeightLog;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ClientController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $coach = $request->user();

        $clients = ClientProfile::with(['coach', 'package', 'weightLogs', 'coachingSessions'])
            ->where('gym_id', $coach->gym_id)
            ->where('coach_id', $coach->id)
            ->where('is_active', true)
            ->orderBy('name')
            ->get();

        return response()->json([
            'success' => true,
            'data' => ClientResource::collection($clients),
        ]);
    }

    public function logWeight(int $clientId, Request $request): JsonResponse
    {
        $coach = $request->user();

        $client = ClientProfile::where('gym_id', $coach->gym_id)
            ->where('coach_id', $coach->id)
            ->findOrFail($clientId);

        $validated = $request->validate([
            'weight_kg' => ['required', 'numeric', 'min:20', 'max:500'],
            'date' => ['nullable', 'date'],
        ]);

        $log = WeightLog::create([
            'gym_id' => $coach->gym_id,
            'client_id' => $client->id,
            'weight_kg' => $validated['weight_kg'],
            'date' => isset($validated['date']) ? Carbon::parse($validated['date']) : Carbon::now(),
        ]);

        $client->weight_kg = $validated['weight_kg'];
        $client->save();

        return response()->json([
            'success' => true,
            'message' => 'Weight logged successfully.',
            'data' => [
                'date' => $log->date->toIso8601String(),
                'weightKg' => (float) $log->weight_kg,
            ],
        ], 201);
    }
}

