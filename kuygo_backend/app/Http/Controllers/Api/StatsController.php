<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Driver;
use App\Models\Order;
use App\Models\Passenger;
use App\Models\Payment;
use Illuminate\Http\JsonResponse;

class StatsController extends Controller
{
    public function index(): JsonResponse
    {
        return response()->json([
            'success' => true,
            'data' => [
                'passengers_total' => Passenger::count(),
                'drivers_total' => Driver::count(),
                'drivers_online' => Driver::where('is_online', true)->count(),
                'drivers_pending' => Driver::where('status', 'pending')->count(),
                'orders_total' => Order::count(),
                'orders_completed' => Order::where('status', 'completed')->count(),
                'revenue_paid' => (int) Payment::where('status', 'paid')->sum('amount'),
            ],
        ]);
    }
}
