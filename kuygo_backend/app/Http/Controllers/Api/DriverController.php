<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Driver;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class DriverController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Driver::query()->latest();

        if ($q = trim((string) $request->query('q', ''))) {
            $query->where(function ($sub) use ($q) {
                $sub->where('name', 'like', "%{$q}%")
                    ->orWhere('email', 'like', "%{$q}%")
                    ->orWhere('plate_number', 'like', "%{$q}%");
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
        $data = $request->validate($this->rules());

        $driver = Driver::create($data);

        return response()->json([
            'success' => true,
            'message' => 'Driver berhasil dibuat',
            'data' => $driver,
        ], 201);
    }

    public function show(Driver $driver): JsonResponse
    {
        $driver->load('orders');

        return response()->json([
            'success' => true,
            'data' => $driver,
        ]);
    }

    public function update(Request $request, Driver $driver): JsonResponse
    {
        $data = $request->validate($this->rules($driver->id, true));

        $driver->update($data);

        return response()->json([
            'success' => true,
            'message' => 'Driver berhasil diperbarui',
            'data' => $driver->fresh(),
        ]);
    }

    public function uploadDocument(Request $request): JsonResponse
    {
        $data = $request->validate([
            'type' => ['required', 'in:vehicle,stnk,sim'],
            'file' => ['required', 'file', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
        ]);

        $path = $request->file('file')->store('driver-docs', 'public');
        if ($path === false) {
            return response()->json([
                'success' => false,
                'message' => 'Gagal menyimpan dokumen',
            ], 500);
        }

        return response()->json([
            'success' => true,
            'message' => 'Dokumen driver berhasil diunggah',
            'data' => [
                'type' => $data['type'],
                'path' => $path,
                'url' => '/storage/'.$path,
            ],
        ], 201);
    }

    public function destroy(Driver $driver): JsonResponse
    {
        $driver->delete();

        return response()->json([
            'success' => true,
            'message' => 'Driver berhasil dihapus',
        ]);
    }

    private function rules(?int $ignoreId = null, bool $partial = false): array
    {
        $required = $partial ? 'sometimes' : 'required';
        $unique = 'unique:drivers,email'.($ignoreId ? ','.$ignoreId : '');

        return [
            'name' => [$required, 'string', 'max:120'],
            'email' => [$required, 'email', 'max:120', $unique],
            'phone' => ['nullable', 'string', 'max:30'],
            'address' => ['nullable', 'string'],
            'birth_date' => ['nullable', 'date'],
            'vehicle_category' => ['nullable', 'in:Motor,Mobil'],
            'vehicle_brand' => ['nullable', 'string', 'max:120'],
            'plate_number' => ['nullable', 'string', 'max:20'],
            'stnk_number' => ['nullable', 'string', 'max:50'],
            'sim_number' => ['nullable', 'string', 'max:50'],
            'vehicle_photo_url' => ['nullable', 'string', 'max:500'],
            'stnk_photo_url' => ['nullable', 'string', 'max:500'],
            'sim_photo_url' => ['nullable', 'string', 'max:500'],
            'status' => ['nullable', 'in:pending,approved,suspended'],
            'is_online' => ['nullable', 'boolean'],
            'latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'longitude' => ['nullable', 'numeric', 'between:-180,180'],
            'rating' => ['nullable', 'numeric', 'min:0', 'max:5'],
        ];
    }
}
