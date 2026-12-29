<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Driver;
use App\Models\Order;
use App\Models\Passenger;
use App\Models\Payment;
use App\Services\MidtransService;
use Illuminate\View\View;

class DashboardController extends Controller
{
    public function index(MidtransService $midtrans): View
    {
        $totalRevenue = (int) Payment::where('status', 'paid')->sum('amount');
        $cashRevenue = (int) Payment::where('status', 'paid')
            ->whereIn('method', ['tunai', 'cash'])
            ->sum('amount');
        $midtransRevenue = max(0, $totalRevenue - $cashRevenue);

        $stats = [
            'passengers' => Passenger::count(),
            'drivers' => Driver::count(),
            'drivers_online' => Driver::where('is_online', true)->count(),
            'drivers_pending' => Driver::where('status', 'pending')->count(),
            'orders' => Order::count(),
            'orders_in_progress' => Order::whereIn('status', ['accepted', 'on_trip', 'arrived'])->count(),
            'orders_completed' => Order::where('status', 'completed')->count(),
            'orders_cancelled' => Order::where('status', 'cancelled')->count(),
            'revenue' => $totalRevenue,
            'midtrans_revenue' => $midtransRevenue,
            'cash_revenue' => $cashRevenue,
            'payments_pending' => Payment::where('status', 'pending')->count(),
        ];

        $orderByStatus = Order::selectRaw('status, COUNT(*) as total')
            ->groupBy('status')
            ->pluck('total', 'status');

        $recentOrders = Order::with(['passenger', 'driver'])
            ->latest()
            ->limit(8)
            ->get();

        $cancelledOrders = Order::with(['passenger', 'driver'])
            ->where('status', 'cancelled')
            ->latest()
            ->limit(6)
            ->get();

        $recentPayments = Payment::with(['order.passenger', 'order.driver'])
            ->latest()
            ->limit(6)
            ->get();

        $midtransConfigured = $midtrans->isConfigured();
        $midtransMode = config('services.midtrans.is_production') ? 'Production' : 'Sandbox';

        return view('admin.dashboard', compact(
            'stats',
            'orderByStatus',
            'recentOrders',
            'cancelledOrders',
            'recentPayments',
            'midtransConfigured',
            'midtransMode'
        ));
    }
}
