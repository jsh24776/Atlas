<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Resources\PackageResource;
use App\Models\Package;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PackageController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $packages = Package::where('gym_id', $request->user()->gym_id)
            ->orderBy('price')
            ->get();

        return response()->json([
            'success' => true,
            'data' => PackageResource::collection($packages),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'title' => ['required', 'string', 'max:255'],
            'total_sessions' => ['required', 'integer', 'min:1'],
            'price' => ['required', 'numeric', 'min:0'],
            'description' => ['nullable', 'string'],
        ]);

        $package = Package::create([
            'gym_id' => $request->user()->gym_id,
            'title' => trim($validated['title']),
            'total_sessions' => $validated['total_sessions'],
            'price' => $validated['price'],
            'description' => $validated['description'] ?? '',
            'is_active' => true,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Package created successfully.',
            'data' => new PackageResource($package),
        ], 201);
    }

    public function toggleActive(int $id, Request $request): JsonResponse
    {
        $package = Package::where('gym_id', $request->user()->gym_id)->findOrFail($id);
        $package->is_active = ! $package->is_active;
        $package->save();

        return response()->json([
            'success' => true,
            'message' => $package->is_active ? 'Package enabled.' : 'Package disabled.',
            'data' => new PackageResource($package),
        ]);
    }
}

