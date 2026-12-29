<?php

namespace App\Services;

use App\Models\Order;
use App\Models\Payment;
use Illuminate\Support\Facades\Http;

class MidtransService
{
    public function isConfigured(): bool
    {
        return filled(config('services.midtrans.server_key'));
    }

    public function snapBaseUrl(): string
    {
        return config('services.midtrans.is_production')
            ? 'https://app.midtrans.com'
            : 'https://app.sandbox.midtrans.com';
    }

    public function apiBaseUrl(): string
    {
        return config('services.midtrans.is_production')
            ? 'https://api.midtrans.com'
            : 'https://api.sandbox.midtrans.com';
    }

    /**
     * Cek status transaksi langsung ke API Midtrans (dipakai saat webhook
     * tidak bisa menjangkau backend lokal).
     */
    public function transactionStatus(string $midtransOrderId): ?array
    {
        $serverKey = (string) config('services.midtrans.server_key');
        if ($serverKey === '') {
            return null;
        }

        $response = Http::withBasicAuth($serverKey, '')
            ->acceptJson()
            ->timeout(15)
            ->get($this->apiBaseUrl().'/v2/'.$midtransOrderId.'/status');

        return $response->successful() ? $response->json() : null;
    }

    /**
     * Buat transaksi Snap dan kembalikan token + redirect_url.
     * Mengembalikan null bila Midtrans menolak / gagal dihubungi.
     */
    public function createSnapTransaction(Order $order, string $midtransOrderId, ?string $method = null): ?array
    {
        $serverKey = (string) config('services.midtrans.server_key');

        $payload = [
            'transaction_details' => [
                'order_id' => $midtransOrderId,
                'gross_amount' => (int) $order->fare,
            ],
            'customer_details' => [
                'first_name' => $order->passenger->name ?? 'Penumpang KuyGo',
                'email' => $order->passenger->email ?? 'passenger@kuygo.id',
                'phone' => $order->passenger->phone ?? '081234567890',
            ],
            'item_details' => [[
                'id' => 'ORDER-'.$order->id,
                'price' => (int) $order->fare,
                'quantity' => 1,
                'name' => mb_substr(trim(($order->ride_type ?: 'KuyGo').' '.$order->order_code), 0, 50),
            ]],
            'callbacks' => [
                'finish' => 'https://kuygo.id/payment-finish',
            ],
        ];

        $enabledPayments = $this->enabledPayments($method);
        if ($enabledPayments !== null) {
            $payload['enabled_payments'] = $enabledPayments;
        }

        $response = Http::withBasicAuth($serverKey, '')
            ->acceptJson()
            ->timeout(15)
            ->post($this->snapBaseUrl().'/snap/v1/transactions', $payload);

        if (! $response->successful()) {
            return null;
        }

        $token = $response->json('token');
        $redirectUrl = $response->json('redirect_url');
        if (! $token || ! $redirectUrl) {
            return null;
        }

        return [
            'token' => $token,
            'redirect_url' => $redirectUrl,
        ];
    }

    /**
     * Peta metode pembayaran aplikasi ke channel Midtrans Snap.
     */
    public function enabledPayments(?string $method): ?array
    {
        return match ($method) {
            'gopay' => ['gopay'],
            'dana' => ['other_qris'],
            'transfer_bank' => ['bca_va', 'bni_va', 'bri_va', 'permata_va', 'other_va'],
            'qris' => ['other_qris'],
            default => null,
        };
    }

    /**
     * order_id Snap berformat "{order_code}-P{payment_id}".
     */
    public function baseOrderCode(string $midtransOrderId): string
    {
        return (string) preg_replace('/-P\d+$/', '', $midtransOrderId);
    }

    public function isValidSignature(array $payload): bool
    {
        $serverKey = (string) config('services.midtrans.server_key');
        if ($serverKey === '') {
            return false;
        }

        $raw = ($payload['order_id'] ?? '')
            .($payload['status_code'] ?? '')
            .($payload['gross_amount'] ?? '')
            .$serverKey;

        return hash_equals(hash('sha512', $raw), (string) ($payload['signature_key'] ?? ''));
    }

    /**
     * Terjemahkan payment_type Midtrans ke id metode aplikasi.
     */
    public function mapPaymentType(?string $paymentType): string
    {
        return match ($paymentType) {
            'gopay' => 'gopay',
            'qris' => 'qris',
            'bank_transfer', 'echannel', 'bca_va', 'bni_va', 'bri_va', 'permata_va' => 'transfer_bank',
            default => $paymentType ?: 'midtrans',
        };
    }

    /**
     * Sinkronkan satu record Payment dengan API Midtrans berdasarkan "{order_code}-P{id}".
     */
    public function syncPayment(Payment $payment): string
    {
        if ($payment->status === 'paid') {
            return 'paid';
        }
        if (! $this->isConfigured()) {
            return 'unconfigured';
        }

        $order = $payment->order;
        if (! $order) {
            return 'not_found';
        }

        $midtransOrderId = $order->order_code.'-P'.$payment->id;
        $status = $this->transactionStatus($midtransOrderId);
        if ($status === null) {
            return 'not_found';
        }

        $transactionStatus = (string) ($status['transaction_status'] ?? '');
        $method = $this->mapPaymentType($status['payment_type'] ?? null);

        if (in_array($transactionStatus, ['capture', 'settlement'], true)) {
            $payment->update([
                'status' => 'paid',
                'method' => $method,
                'paid_at' => now(),
            ]);
            $order->update([
                'payment_method' => $method,
                'payment_status' => 'paid',
            ]);
            return 'paid';
        }

        if (in_array($transactionStatus, ['deny', 'cancel', 'expire', 'failure'], true)) {
            $payment->update(['status' => 'failed']);
            return 'failed';
        }

        return 'pending';
    }
}
