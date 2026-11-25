<?php

namespace App\Http\Controllers\Api\V1\Coach;

use App\Http\Controllers\Controller;
use App\Http\Resources\CoachResource;
use App\Models\CoachProfile;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ProfileController extends Controller
{
    public function update(Request $request): JsonResponse
    {
        $coach = $request->user();

        $validated = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'max:255'],
            'specialty' => ['sometimes', 'required', 'string', 'max:255'],
            'avatar_url' => ['nullable', 'string', 'max:500'],
        ]);

        DB::transaction(function () use ($coach, $validated) {
            if (isset($validated['name'])) {
                $coach->name = trim($validated['name']);
            }
            if (array_key_exists('avatar_url', $validated)) {
                $coach->avatar_url = $validated['avatar_url'];
            }
            $coach->save();

            $profile = CoachProfile::firstOrCreate(
                ['user_id' => $coach->id],
                ['gym_id' => $coach->gym_id]
            );

            if (isset($validated['specialty'])) {
                $profile->specialty = trim($validated['specialty']);
                $profile->save();
            }
        });

        return response()->json([
            'success' => true,
            'message' => 'Profile updated successfully.',
            'data' => new CoachResource($coach->fresh('coachProfile')),
        ]);
    }
}

