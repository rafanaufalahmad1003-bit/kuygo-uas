<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Payment;
use App\Services\MidtransService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class PaymentController extends Controller
{
    public function index(Request $request, MidtransService $midtrans): View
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
        $totalCashPaid = (int) Payment::query()
            ->where('status', 'paid')
            ->whereIn('method', ['tunai', 'cash'])
            ->sum('amount');
        $totalMidtransPaid = max(0, $totalPaid - $totalCashPaid);
        $pendingCount = Payment::query()->where('status', 'pending')->count();
        $midtransConfigured = $midtrans->isConfigured();
        $midtransMode = config('services.midtrans.is_production') ? 'Production' : 'Sandbox';

        return view('admin.payments.index', compact(
            'payments',
            'totalPaid',
            'totalCashPaid',
            'totalMidtransPaid',
            'pendingCount',
            'midtransConfigured',
            'midtransMode'
        ));
    }

    public function sync(Payment $payment, MidtransService $midtrans): RedirectResponse
    {
        $result = $midtrans->syncPayment($payment->load('order'));
        $code = $payment->order?->order_code ?? ('#'.$payment->id);

        return match ($result) {
            'paid' => back()->with('success', "Transaksi Midtrans {$code}-P{$payment->id} terkonfirmasi LUNAS."),
            'failed' => back()->with('success', "Transaksi Midtrans {$code}-P{$payment->id} berstatus gagal/kadaluarsa."),
            'pending' => back()->with('success', "Transaksi Midtrans {$code}-P{$payment->id} masih menunggu pembayaran di Midtrans."),
            'unconfigured' => back()->withErrors(['midtrans' => 'MIDTRANS_SERVER_KEY belum dikonfigurasi di server.']),
            default => back()->withErrors(['midtrans' => "Transaksi {$code}-P{$payment->id} belum ditemukan di Midtrans (mungkin belum dibuka user atau transaksi Tunai)."]),
        };
    }
}
