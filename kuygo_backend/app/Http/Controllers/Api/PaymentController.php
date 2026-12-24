<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Services\MidtransService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PaymentController extends Controller
{
    public function createSnap(Request $request, Order $order, MidtransService $midtrans): JsonResponse
    {
        $data = $request->validate([
            'method' => ['nullable', 'string', 'max:30'],
        ]);

        if ($order->payment_status === 'paid') {
            return response()->json([
                'success' => true,
                'message' => 'Pesanan sudah dibayar',
                'data' => [
                    'already_paid' => true,
                    'simulated' => false,
                    'order' => $order->load(['passenger', 'driver', 'payments']),
                ],
            ]);
        }

        $method = $data['method'] ?? $order->payment_method ?? 'qris';
        $payment = $order->payments()->create([
            'method' => $method,
            'amount' => $order->fare,
            'status' => 'pending',
        ]);

        if (! $midtrans->isConfigured()) {
            $payment->update(['status' => 'paid', 'paid_at' => now()]);
            $order->update(['payment_method' => $method, 'payment_status' => 'paid']);

            return response()->json([
                'success' => true,
                'message' => 'Pembayaran disimulasikan karena MIDTRANS_SERVER_KEY belum diisi',
                'data' => [
                    'simulated' => true,
                    'already_paid' => false,
                    'payment' => $payment->fresh(),
                    'order' => $order->fresh(['passenger', 'driver', 'payments']),
                ],
            ]);
        }

        $midtransOrderId = $order->order_code.'-P'.$payment->id;
        $snap = $midtrans->createSnapTransaction($order->loadMissing('passenger'), $midtransOrderId, $method);

        if ($snap === null) {
            $payment->update(['status' => 'failed']);

            return response()->json([
                'success' => false,
                'message' => 'Gagal membuat transaksi Midtrans',
            ], 502);
        }

        return response()->json([
            'success' => true,
            'message' => 'Transaksi Midtrans dibuat',
            'data' => [
                'simulated' => false,
                'already_paid' => false,
                'payment' => $payment,
                'token' => $snap['token'],
                'redirect_url' => $snap['redirect_url'],
            ],
        ]);
    }

    public function syncStatus(Order $order, MidtransService $midtrans): JsonResponse
    {
        if ($order->payment_status !== 'paid') {
            $payment = $order->payments()->where('status', 'pending')->latest()->first();

            if ($payment && $midtrans->isConfigured()) {
                $midtransOrderId = $order->order_code.'-P'.$payment->id;
                $status = $midtrans->transactionStatus($midtransOrderId);
                $transactionStatus = (string) ($status['transaction_status'] ?? '');
                $method = $midtrans->mapPaymentType($status['payment_type'] ?? null);

                if (in_array($transactionStatus, ['capture', 'settlement'], true)) {
                    $payment->update(['status' => 'paid', 'paid_at' => now(), 'method' => $method]);
                    $order->update(['payment_method' => $method, 'payment_status' => 'paid']);
                } elseif (in_array($transactionStatus, ['deny', 'cancel', 'expire', 'failure'], true)) {
                    $payment->update(['status' => 'failed', 'method' => $method]);
                }
            }
        }

        return response()->json([
            'success' => true,
            'message' => 'Status pembayaran diperbarui',
            'data' => [
                'order' => $order->fresh(['passenger', 'driver', 'payments']),
            ],
        ]);
    }

    public function midtransNotification(Request $request, MidtransService $midtrans): JsonResponse
    {
        $payload = $request->all();

        if (! $midtrans->isValidSignature($payload)) {
            return response()->json([
                'success' => false,
                'message' => 'Signature Midtrans tidak valid',
            ], 403);
        }

        $midtransOrderId = (string) ($payload['order_id'] ?? '');
        $orderCode = $midtrans->baseOrderCode($midtransOrderId);
        $order = Order::query()->where('order_code', $orderCode)->latest()->first();

        if (! $order) {
            return response()->json([
                'success' => false,
                'message' => 'Order tidak ditemukan',
            ], 404);
        }

        $payment = null;
        if (preg_match('/-P(\d+)$/', $midtransOrderId, $match)) {
            $payment = $order->payments()->find((int) $match[1]);
        }
        $payment ??= $order->payments()->latest()->first();

        $transactionStatus = (string) ($payload['transaction_status'] ?? '');
        $method = $midtrans->mapPaymentType($payload['payment_type'] ?? null);

        if (in_array($transactionStatus, ['capture', 'settlement'], true)) {
            if ($payment) {
                $payment->update(['status' => 'paid', 'paid_at' => now(), 'method' => $method]);
            }
            $order->update(['payment_method' => $method, 'payment_status' => 'paid']);
        } elseif (in_array($transactionStatus, ['deny', 'cancel', 'expire', 'failure'], true)) {
            if ($payment && $payment->status !== 'paid') {
                $payment->update(['status' => 'failed', 'method' => $method]);
            }
        }

        return response()->json([
            'success' => true,
            'message' => 'Notifikasi Midtrans diproses',
        ]);
    }
}
