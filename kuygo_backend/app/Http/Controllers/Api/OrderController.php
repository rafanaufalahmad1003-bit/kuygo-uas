<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Services\FcmService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

class OrderController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Order::query()->with(['passenger', 'driver'])->latest();

        if ($q = trim((string) $request->query('q', ''))) {
            $query->where(function ($sub) use ($q) {
                $sub->where('order_code', 'like', "%{$q}%")
                    ->orWhere('pickup_address', 'like', "%{$q}%")
                    ->orWhere('destination_address', 'like', "%{$q}%");
            });
        }

        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        if ($passengerId = $request->query('passenger_id')) {
            $query->where('passenger_id', $passengerId);
        }

        if ($driverId = $request->query('driver_id')) {
            $query->where('driver_id', $driverId);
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

    public function store(Request $request, FcmService $fcm): JsonResponse
    {
        $data = $request->validate($this->rules());

        if (empty($data['order_code'])) {
            $data['order_code'] = 'KYG-'.now()->format('ymd').'-'.strtoupper(Str::random(5));
        }
        if (empty($data['ordered_at'])) {
            $data['ordered_at'] = now();
        }

        $order = Order::create($data);

        if ($order->payment_status === 'paid' && $order->fare > 0) {
            $order->payments()->create([
                'method' => $order->payment_method ?? 'cash',
                'amount' => $order->fare,
                'status' => 'paid',
                'paid_at' => now(),
            ]);
        }

        try {
            $fcm->sendToRole(
                'driver',
                'Order Baru KuyGo',
                "Order {$order->order_code}: {$order->pickup_address} → {$order->destination_address}",
                ['order_id' => (string) $order->id, 'type' => 'order_created']
            );
        } catch (\Throwable $e) {
            Log::warning('[KuyGo FCM] Gagal kirim notifikasi order baru: '.$e->getMessage());
        }

        return response()->json([
            'success' => true,
            'message' => 'Order berhasil dibuat',
            'data' => $order->load(['passenger', 'driver', 'payments']),
        ], 201);
    }

    public function show(Order $order): JsonResponse
    {
        $order->load(['passenger', 'driver', 'payments']);

        return response()->json([
            'success' => true,
            'data' => $order,
        ]);
    }

    public function update(Request $request, Order $order, FcmService $fcm): JsonResponse
    {
        $data = $request->validate($this->rules($order->id, true));

        $order->update($data);

        if ($order->payment_status === 'paid' && $order->payments()->count() === 0) {
            $order->payments()->create([
                'method' => $order->payment_method ?? 'cash',
                'amount' => $order->fare,
                'status' => 'paid',
                'paid_at' => now(),
            ]);
        }

        if ($order->wasChanged('status')) {
            try {
                $fcm->sendToRole(
                    'passenger',
                    'Status Pesanan Diperbarui',
                    "Order {$order->order_code} sekarang berstatus {$order->status}.",
                    ['order_id' => (string) $order->id, 'type' => 'order_status', 'status' => (string) $order->status]
                );
            } catch (\Throwable $e) {
                Log::warning('[KuyGo FCM] Gagal kirim notifikasi status order: '.$e->getMessage());
            }
        }

        return response()->json([
            'success' => true,
            'message' => 'Order berhasil diperbarui',
            'data' => $order->fresh(['passenger', 'driver', 'payments']),
        ]);
    }

    public function destroy(Order $order): JsonResponse
    {
        $order->delete();

        return response()->json([
            'success' => true,
            'message' => 'Order berhasil dihapus',
        ]);
    }

    private function rules(?int $ignoreId = null, bool $partial = false): array
    {
        $required = $partial ? 'sometimes' : 'required';
        $unique = 'unique:orders,order_code'.($ignoreId ? ','.$ignoreId : '');

        return [
            'order_code' => ['nullable', 'string', 'max:30', $unique],
            'passenger_id' => ['nullable', 'exists:passengers,id'],
            'driver_id' => ['nullable', 'exists:drivers,id'],
            'pickup_address' => [$required, 'string', 'max:255'],
            'destination_address' => [$required, 'string', 'max:255'],
            'ride_type' => ['nullable', 'string', 'max:40'],
            'distance_km' => ['nullable', 'numeric', 'min:0', 'max:9999'],
            'duration_minutes' => ['nullable', 'integer', 'min:0'],
            'fare' => ['nullable', 'integer', 'min:0'],
            'payment_method' => ['nullable', 'string', 'max:40'],
            'payment_status' => ['nullable', 'in:unpaid,paid,refunded'],
            'status' => ['nullable', 'in:pending,accepted,on_trip,arrived,completed,cancelled'],
            'ordered_at' => ['nullable', 'date'],
        ];
    }
}
