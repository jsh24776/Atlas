<?php

namespace App\Http\Controllers\Api\V1;

use App\Enums\SubscriptionStatus;
use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Http\Resources\GymResource;
use App\Http\Resources\UserResource;
use App\Models\Gym;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    /**
     * Authenticate user, verify credentials and active status, return Sanctum token.
     */
    public function login(Request $request): JsonResponse
    {
        $request->validate([
            'email' => ['required', 'string', 'email'],
            'password' => ['required', 'string'],
        ]);

        $user = User::with('gym', 'coachProfile')
            ->where('email', strtolower(trim($request->email)))
            ->first();

        if (! $user || ! Hash::check($request->password, $user->password)) {
            return response()->json([
                'success' => false,
                'message' => 'Invalid email or password.',
            ], 401);
        }

        if (! $user->is_active) {
            return response()->json([
                'success' => false,
                'message' => 'Your account has been deactivated. Please contact your gym administrator.',
            ], 403);
        }

        $token = $user->createToken('atlas_mobile_token')->plainTextToken;

        return response()->json([
            'success' => true,
            'token' => $token,
            'user' => new UserResource($user),
            'gym' => new GymResource($user->gym),
            'coachId' => $user->role === UserRole::Coach->value ? (string) $user->id : 'coach_alex',
            'passwordChangeRequired' => (bool) $user->password_change_required,
            'isSubscriptionActive' => $user->gym ? $user->gym->isSubscriptionActive() : true,
        ]);
    }

    /**
     * Revoke current Sanctum access token.
     */
    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json([
            'success' => true,
            'message' => 'Logged out successfully.',
        ]);
    }

    /**
     * Return authenticated user profile and gym info.
     */
    public function me(Request $request): JsonResponse
    {
        $user = $request->user()->load('gym', 'coachProfile');

        return response()->json([
            'success' => true,
            'user' => new UserResource($user),
            'gym' => new GymResource($user->gym),
            'coachId' => $user->role === UserRole::Coach->value ? (string) $user->id : 'coach_alex',
            'isSubscriptionActive' => $user->gym ? $user->gym->isSubscriptionActive() : true,
        ]);
    }

    /**
     * Register a new Gym with an Owner (Admin) and start a 7-day free trial.
     */
    public function register(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'gym_name' => ['required', 'string', 'max:255'],
            'gym_email' => ['required', 'string', 'email', 'max:255'],
            'gym_contact_number' => ['nullable', 'string', 'max:50'],
            'gym_address' => ['nullable', 'string', 'max:255'],
            'gym_type' => ['nullable', 'string', 'max:100'],
            'owner_name' => ['required', 'string', 'max:255'],
            'owner_email' => ['required', 'string', 'email', 'max:255', 'unique:users,email'],
            'owner_username' => ['nullable', 'string', 'max:50'],
            'owner_contact_number' => ['nullable', 'string', 'max:50'],
            'password' => ['required', 'string', 'min:8'],
        ]);

        $now = Carbon::now();
        $slug = 'gym_' . $now->getTimestampMs();

        $gym = Gym::create([
            'slug' => $slug,
            'name' => trim($validated['gym_name']),
            'email' => strtolower(trim($validated['gym_email'])),
            'contact_number' => $validated['gym_contact_number'] ?? '',
            'address' => $validated['gym_address'] ?? '',
            'gym_type' => $validated['gym_type'] ?? 'Performance Center',
            'subscription_status' => SubscriptionStatus::FreeTrial->value,
            'trial_start_date' => $now,
            'trial_end_date' => $now->copy()->addDays(7),
        ]);

        $owner = User::create([
            'gym_id' => $gym->id,
            'role' => UserRole::Admin->value,
            'name' => trim($validated['owner_name']),
            'email' => strtolower(trim($validated['owner_email'])),
            'username' => $validated['owner_username'] ?? null,
            'phone' => $validated['owner_contact_number'] ?? '',
            'is_active' => true,
            'password_change_required' => false,
            'password' => Hash::make($validated['password']),
        ]);

        $gym->update(['owner_id' => $owner->id]);

        $token = $owner->createToken('atlas_mobile_token')->plainTextToken;

        return response()->json([
            'success' => true,
            'token' => $token,
            'user' => new UserResource($owner),
            'gym' => new GymResource($gym),
            'message' => 'Gym registration successful. 7-day free trial started.',
        ], 201);
    }

    /**
     * Change authenticated user's password.
     */
    public function changePassword(Request $request): JsonResponse
    {
        $user = $request->user();

        $request->validate([
            'current_password' => $user->password_change_required ? ['nullable', 'string'] : ['required', 'string'],
            'new_password' => ['required', 'string', 'min:8'],
        ]);

        if (! $user->password_change_required) {
            if (! Hash::check($request->current_password, $user->password)) {
                return response()->json([
                    'success' => false,
                    'message' => 'Current password is incorrect.',
                ], 422);
            }
        }

        $user->password = Hash::make($request->new_password);
        $user->password_change_required = false;
        $user->save();

        return response()->json([
            'success' => true,
            'message' => 'Password updated successfully.',
        ]);
    }
}

