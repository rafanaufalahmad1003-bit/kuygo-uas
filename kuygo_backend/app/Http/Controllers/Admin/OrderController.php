<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Services\FcmService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\View\View;

class OrderController extends Controller
{
    public function index(Request $request): View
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

        if ($payment = $request->query('payment_status')) {
            $query->where('payment_status', $payment);
        }

        $orders = $query->paginate(15)->withQueryString();

        return view('admin.orders.index', compact('orders'));
    }

    public function trips(Request $request): View
    {
        $query = Order::query()->with(['passenger', 'driver'])->latest();

        if ($q = trim((string) $request->query('q', ''))) {
            $query->where(function ($sub) use ($q) {
                $sub->where('order_code', 'like', "%{$q}%")
                    ->orWhere('pickup_address', 'like', "%{$q}%")
                    ->orWhere('destination_address', 'like', "%{$q}%")
                    ->orWhereHas('driver', function ($dq) use ($q) {
                        $dq->where('name', 'like', "%{$q}%")
                            ->orWhere('plate_number', 'like', "%{$q}%");
                    })
                    ->orWhereHas('passenger', function ($pq) use ($q) {
                        $pq->where('name', 'like', "%{$q}%");
                    });
            });
        }

        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        if ($driverId = $request->query('driver_id')) {
            $query->where('driver_id', $driverId);
        }

        $trips = $query->paginate(15)->withQueryString();
        $statusCounts = Order::selectRaw('status, COUNT(*) as total')
            ->groupBy('status')
            ->pluck('total', 'status');
        $drivers = \App\Models\Driver::orderBy('name')->get(['id', 'name', 'plate_number']);

        return view('admin.trips.index', compact('trips', 'statusCounts', 'drivers'));
    }

    public function updateStatus(Request $request, Order $order, FcmService $fcm): RedirectResponse
    {
        $data = $request->validate([
            'status' => ['required', 'in:pending,accepted,on_trip,arrived,completed,cancelled'],
        ]);

        $order->update($data);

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

        return back()->with('success', "Status order {$order->order_code} diubah menjadi {$order->status}.");
    }

    public function destroy(Order $order): RedirectResponse
    {
        $code = $order->order_code;
        $order->delete();

        return back()->with('success', "Order {$code} dihapus.");
    }
}
