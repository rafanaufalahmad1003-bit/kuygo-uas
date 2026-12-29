<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Driver;
use App\Models\Order;
use App\Models\Passenger;
use App\Models\Payment;
use Illuminate\View\View;

class DashboardController extends Controller
{
    public function index(): View
    {
        $stats = [
            'passengers' => Passenger::count(),
            'drivers' => Driver::count(),
            'drivers_online' => Driver::where('is_online', true)->count(),
            'drivers_pending' => Driver::where('status', 'pending')->count(),
            'orders' => Order::count(),
            'orders_in_progress' => Order::whereIn('status', ['accepted', 'on_trip', 'arrived'])->count(),
            'orders_completed' => Order::where('status', 'completed')->count(),
            'orders_cancelled' => Order::where('status', 'cancelled')->count(),
            'revenue' => (int) Payment::where('status', 'paid')->sum('amount'),
        ];

        $orderByStatus = Order::selectRaw('status, COUNT(*) as total')
            ->groupBy('status')
            ->pluck('total', 'status');

        $recentOrders = Order::with(['passenger', 'driver'])
            ->latest()
            ->limit(8)
            ->get();

        return view('admin.dashboard', compact('stats', 'orderByStatus', 'recentOrders'));
    }
}
