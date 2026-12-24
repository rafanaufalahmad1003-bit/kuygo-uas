<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Passenger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PassengerController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Passenger::query()->latest();

        if ($q = trim((string) $request->query('q', ''))) {
            $query->where(function ($sub) use ($q) {
                $sub->where('name', 'like', "%{$q}%")
                    ->orWhere('email', 'like', "%{$q}%")
                    ->orWhere('phone', 'like', "%{$q}%");
            });
        }

        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        $page = $query->paginate(20);

        return response()->json([
            'success' => true,
            'data' => $page->items(),
            'meta' => [
                'current_page' => $page->currentPage(),
                'last_page' => $page->lastPage(),
                'total' => $page->total(),
            ],
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:120'],
            'email' => ['required', 'email', 'max:120', 'unique:passengers,email'],
            'phone' => ['nullable', 'string', 'max:30'],
            'photo_url' => ['nullable', 'string', 'max:500'],
            'auth_provider' => ['nullable', 'in:email,google'],
            'status' => ['nullable', 'in:active,suspended'],
        ]);

        $passenger = Passenger::create($data);

        return response()->json([
            'success' => true,
            'message' => 'Passenger berhasil dibuat',
            'data' => $passenger,
        ], 201);
    }

    public function show(Passenger $passenger): JsonResponse
    {
        $passenger->load('orders');

        return response()->json([
            'success' => true,
            'data' => $passenger,
        ]);
    }

    public function update(Request $request, Passenger $passenger): JsonResponse
    {
        $data = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'max:120'],
            'email' => ['sometimes', 'required', 'email', 'max:120', 'unique:passengers,email,'.$passenger->id],
            'phone' => ['nullable', 'string', 'max:30'],
            'photo_url' => ['nullable', 'string', 'max:500'],
            'auth_provider' => ['nullable', 'in:email,google'],
            'status' => ['nullable', 'in:active,suspended'],
        ]);

        $passenger->update($data);

        return response()->json([
            'success' => true,
            'message' => 'Passenger berhasil diperbarui',
            'data' => $passenger->fresh(),
        ]);
    }

    public function destroy(Passenger $passenger): JsonResponse
    {
        $passenger->delete();

        return response()->json([
            'success' => true,
            'message' => 'Passenger berhasil dihapus',
        ]);
    }
}
