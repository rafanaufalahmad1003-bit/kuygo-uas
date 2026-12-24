<?php

namespace Tests\Feature;

use App\Models\Order;
use App\Models\Passenger;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request as HttpRequest;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class ThirdPartyTest extends TestCase
{
    use RefreshDatabase;

    private function auth(): array
    {
        return ['X-API-KEY' => 'test-api-token'];
    }

    private function makeOrder(array $overrides = []): Order
    {
        $passenger = Passenger::create([
            'name' => 'Taki',
            'email' => 'taki-'.uniqid().'@example.com',
            'phone' => '081234567890',
        ]);

        return Order::create(array_merge([
            'order_code' => 'KYG-261224-TEST1',
            'passenger_id' => $passenger->id,
            'pickup_address' => 'Universitas Malikussaleh',
            'destination_address' => 'Ayam Celup',
            'ride_type' => 'KuyRide Motor',
            'distance_km' => 2.4,
            'duration_minutes' => 8,
            'fare' => 14000,
            'payment_method' => 'tunai',
            'payment_status' => 'unpaid',
            'status' => 'completed',
            'ordered_at' => now(),
        ], $overrides));
    }

    public function test_snap_payment_is_simulated_when_midtrans_not_configured(): void
    {
        config(['services.midtrans.server_key' => '']);
        $order = $this->makeOrder();

        $this->withHeaders($this->auth())
            ->postJson("/api/orders/{$order->id}/payments/snap", ['method' => 'gopay'])
            ->assertOk()
            ->assertJsonPath('data.simulated', true)
            ->assertJsonPath('data.order.payment_status', 'paid')
            ->assertJsonPath('data.order.payment_method', 'gopay');

        $this->assertDatabaseHas('payments', [
            'order_id' => $order->id,
            'method' => 'gopay',
            'amount' => 14000,
            'status' => 'paid',
        ]);
    }

    public function test_snap_payment_creates_midtrans_transaction_when_configured(): void
    {
        config(['services.midtrans.server_key' => 'SB-Mid-server-TEST']);
        Http::fake([
            'app.sandbox.midtrans.com/snap/v1/transactions' => Http::response([
                'token' => 'snap-token-123',
                'redirect_url' => 'https://app.sandbox.midtrans.com/snap/v2/vtweb/snap-token-123',
            ], 201),
        ]);

        $order = $this->makeOrder();

        $this->withHeaders($this->auth())
            ->postJson("/api/orders/{$order->id}/payments/snap", ['method' => 'transfer_bank'])
            ->assertOk()
            ->assertJsonPath('data.simulated', false)
            ->assertJsonPath('data.token', 'snap-token-123')
            ->assertJsonPath('data.redirect_url', 'https://app.sandbox.midtrans.com/snap/v2/vtweb/snap-token-123');

        $this->assertDatabaseHas('orders', ['id' => $order->id, 'payment_status' => 'unpaid']);
        $payment = $order->payments()->first();
        $this->assertNotNull($payment);
        $this->assertSame('pending', $payment->status);

        Http::assertSent(function (HttpRequest $request) use ($order, $payment) {
            return $request->url() === 'https://app.sandbox.midtrans.com/snap/v1/transactions'
                && $request->hasHeader('Authorization')
                && $request['transaction_details']['order_id'] === $order->order_code.'-P'.$payment->id
                && $request['transaction_details']['gross_amount'] === 14000
                && $request['enabled_payments'] === ['bca_va', 'bni_va', 'bri_va', 'permata_va', 'other_va'];
        });
    }

    public function test_midtrans_notification_settlement_marks_order_paid(): void
    {
        config(['services.midtrans.server_key' => 'SB-Mid-server-TEST']);
        $order = $this->makeOrder();
        $payment = $order->payments()->create([
            'method' => 'transfer_bank',
            'amount' => 14000,
            'status' => 'pending',
        ]);
        $midtransOrderId = $order->order_code.'-P'.$payment->id;

        $this->postJson('/api/payments/midtrans/notification', [
            'order_id' => $midtransOrderId,
            'status_code' => '200',
            'gross_amount' => '14000.00',
            'transaction_status' => 'settlement',
            'payment_type' => 'qris',
            'signature_key' => 'invalid',
        ])->assertStatus(403);

        $this->postJson('/api/payments/midtrans/notification', [
            'order_id' => $midtransOrderId,
            'status_code' => '200',
            'gross_amount' => '14000.00',
            'transaction_status' => 'settlement',
            'payment_type' => 'qris',
            'signature_key' => hash('sha512', $midtransOrderId.'200'.'14000.00'.'SB-Mid-server-TEST'),
        ])->assertOk();

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'payment_status' => 'paid',
            'payment_method' => 'qris',
        ]);
        $this->assertDatabaseHas('payments', [
            'id' => $payment->id,
            'status' => 'paid',
            'method' => 'qris',
        ]);

        $pendingPayment = $order->payments()->create([
            'method' => 'gopay',
            'amount' => 14000,
            'status' => 'pending',
        ]);
        $expireId = $order->order_code.'-P'.$pendingPayment->id;

        $this->postJson('/api/payments/midtrans/notification', [
            'order_id' => $expireId,
            'status_code' => '407',
            'gross_amount' => '14000.00',
            'transaction_status' => 'expire',
            'payment_type' => 'gopay',
            'signature_key' => hash('sha512', $expireId.'407'.'14000.00'.'SB-Mid-server-TEST'),
        ])->assertOk();

        $this->assertDatabaseHas('payments', ['id' => $pendingPayment->id, 'status' => 'failed']);
        $this->assertDatabaseHas('orders', ['id' => $order->id, 'payment_status' => 'paid']);
    }

    public function test_payment_sync_checks_midtrans_status_and_marks_order_paid(): void
    {
        config(['services.midtrans.server_key' => 'SB-Mid-server-TEST']);
        $order = $this->makeOrder();
        $payment = $order->payments()->create([
            'method' => 'qris',
            'amount' => 14000,
            'status' => 'pending',
        ]);
        $midtransOrderId = $order->order_code.'-P'.$payment->id;

        Http::fake([
            'api.sandbox.midtrans.com/v2/'.$midtransOrderId.'/status' => Http::response([
                'transaction_status' => 'settlement',
                'payment_type' => 'qris',
            ], 200),
        ]);

        $this->withHeaders($this->auth())
            ->postJson("/api/orders/{$order->id}/payments/sync")
            ->assertOk()
            ->assertJsonPath('data.order.payment_status', 'paid')
            ->assertJsonPath('data.order.payment_method', 'qris');

        $this->assertDatabaseHas('payments', [
            'id' => $payment->id,
            'status' => 'paid',
            'method' => 'qris',
        ]);
    }

    public function test_payment_sync_marks_expired_payment_failed(): void
    {
        config(['services.midtrans.server_key' => 'SB-Mid-server-TEST']);
        $order = $this->makeOrder();
        $payment = $order->payments()->create([
            'method' => 'gopay',
            'amount' => 14000,
            'status' => 'pending',
        ]);
        $midtransOrderId = $order->order_code.'-P'.$payment->id;

        Http::fake([
            'api.sandbox.midtrans.com/v2/'.$midtransOrderId.'/status' => Http::response([
                'transaction_status' => 'expire',
                'payment_type' => 'gopay',
            ], 200),
        ]);

        $this->withHeaders($this->auth())
            ->postJson("/api/orders/{$order->id}/payments/sync")
            ->assertOk()
            ->assertJsonPath('data.order.payment_status', 'unpaid');

        $this->assertDatabaseHas('payments', ['id' => $payment->id, 'status' => 'failed']);
    }

    public function test_shipping_rates_simulated_when_rajaongkir_not_configured(): void
    {
        config(['services.rajaongkir.api_key' => '']);

        $response = $this->withHeaders($this->auth())
            ->postJson('/api/shipping/rates', [
                'origin' => 'Lhokseumawe',
                'destination' => 'Banda Aceh',
                'weight' => 2000,
            ]);

        $response->assertOk()
            ->assertJsonPath('data.simulated', true)
            ->assertJsonPath('data.weight', 2000);

        $rates = $response->json('data.rates');
        $this->assertNotEmpty($rates);
        $this->assertArrayHasKey('courier', $rates[0]);
        $this->assertArrayHasKey('cost', $rates[0]);
        $this->assertArrayHasKey('etd', $rates[0]);
    }

    public function test_shipping_rates_use_rajaongkir_when_configured(): void
    {
        config(['services.rajaongkir.api_key' => 'rajaongkir-test-key']);
        Http::fake([
            'rajaongkir.komerce.id/api/v1/destination/domestic-destination*' => Http::response([
                'data' => [['id' => 1234, 'label' => 'Lhokseumawe']],
            ], 200),
            'rajaongkir.komerce.id/api/v1/calculate/domestic-cost' => Http::response([
                'data' => [[
                    'service' => 'REG',
                    'description' => 'Layanan Reguler',
                    'cost' => 18000,
                    'etd' => '2-3 day',
                ]],
            ], 200),
        ]);

        $this->withHeaders($this->auth())
            ->postJson('/api/shipping/rates', [
                'origin' => 'Lhokseumawe',
                'destination' => 'Banda Aceh',
                'weight' => 1000,
                'courier' => 'jne',
            ])
            ->assertOk()
            ->assertJsonPath('data.simulated', false)
            ->assertJsonPath('data.rates.0.courier', 'jne')
            ->assertJsonPath('data.rates.0.service', 'REG')
            ->assertJsonPath('data.rates.0.cost', 18000);

        Http::assertSent(function (HttpRequest $request) {
            return str_contains($request->url(), '/calculate/domestic-cost')
                && $request['origin'] == 1234
                && $request['destination'] == 1234
                && $request['courier'] === 'jne'
                && $request->hasHeader('key', 'rajaongkir-test-key');
        });
    }

    public function test_maps_places_uses_google_and_falls_back_to_osm(): void
    {
        config(['services.google_maps.api_key' => 'gmaps-test-key']);
        Http::fake([
            'maps.googleapis.com/maps/api/geocode/json*' => Http::response([
                'status' => 'OK',
                'results' => [[
                    'place_id' => 'ChIJ-test',
                    'formatted_address' => 'Jl. Medan - Banda Aceh, Lhokseumawe, Aceh, Indonesia',
                    'geometry' => ['location' => ['lat' => 5.18, 'lng' => 97.14]],
                ]],
            ], 200),
        ]);

        $this->withHeaders($this->auth())
            ->getJson('/api/maps/places?q=Universitas Malikussaleh')
            ->assertOk()
            ->assertJsonPath('data.source', 'google')
            ->assertJsonPath('data.places.0.place_id', 'ChIJ-test')
            ->assertJsonPath('data.places.0.title', 'Jl. Medan - Banda Aceh');

        config(['services.google_maps.api_key' => '']);
        Http::fake([
            'nominatim.openstreetmap.org/search*' => Http::response([[
                'place_id' => 998877,
                'display_name' => 'Universitas Malikussaleh, Blang Pulo, Aceh Utara, Aceh, Indonesia',
                'lat' => '5.1801',
                'lon' => '97.1424',
            ]], 200),
        ]);

        $this->withHeaders($this->auth())
            ->getJson('/api/maps/places?q=Universitas Malikussaleh')
            ->assertOk()
            ->assertJsonPath('data.source', 'osm')
            ->assertJsonPath('data.places.0.title', 'Universitas Malikussaleh')
            ->assertJsonPath('data.places.0.latitude', 5.1801);
    }

    public function test_maps_directions_google_and_fallback_estimate(): void
    {
        config(['services.google_maps.api_key' => '']);

        $this->withHeaders($this->auth())
            ->getJson('/api/maps/directions?origin_lat=5.1801&origin_lng=97.1424&destination_lat=5.1805&destination_lng=97.1510')
            ->assertOk()
            ->assertJsonPath('data.source', 'estimate');

        config(['services.google_maps.api_key' => 'gmaps-test-key']);
        Http::fake([
            'maps.googleapis.com/maps/api/directions/json*' => Http::response([
                'status' => 'OK',
                'routes' => [[
                    'legs' => [[
                        'distance' => ['value' => 2500],
                        'duration' => ['value' => 600],
                        'start_address' => 'Kampus',
                        'end_address' => 'Ayam Celup',
                    ]],
                ]],
            ], 200),
        ]);

        $this->withHeaders($this->auth())
            ->getJson('/api/maps/directions?origin_lat=5.1801&origin_lng=97.1424&destination_lat=5.1805&destination_lng=97.1510')
            ->assertOk()
            ->assertJsonPath('data.source', 'google')
            ->assertJsonPath('data.distance_km', 2.5)
            ->assertJsonPath('data.duration_minutes', 10);
    }
}
