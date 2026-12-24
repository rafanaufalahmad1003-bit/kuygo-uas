<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Payment;
use Illuminate\Http\Request;
use Illuminate\View\View;

class PaymentController extends Controller
{
    public function index(Request $request): View
    {
        $query = Payment::query()->with(['order.passenger', 'order.driver'])->latest();

        if ($q = trim((string) $request->query('q', ''))) {
            $query->where(function ($sub) use ($q) {
                $sub->where('method', 'like', "%{$q}%")
                    ->orWhereHas('order', function ($order) use ($q) {
                        $order->where('order_code', 'like', "%{$q}%");
                    });
            });
        }

        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        $payments = $query->paginate(15)->withQueryString();
        $totalPaid = (int) Payment::query()->where('status', 'paid')->sum('amount');

        return view('admin.payments.index', compact('payments', 'totalPaid'));
    }
}
