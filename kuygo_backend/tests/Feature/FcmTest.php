<?php

namespace Tests\Feature;

use App\Models\DeviceToken;
use App\Models\Order;
use App\Models\Passenger;
use App\Services\FcmService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request as HttpRequest;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class FcmTest extends TestCase
{
    use RefreshDatabase;

    private function auth(): array
    {
        return ['X-API-KEY' => 'test-api-token'];
    }

    private function makeServiceAccountFile(): string
    {
        $pem = file_get_contents(base_path('tests/Fixtures/test-fcm-key.pem'));
        $this->assertNotEmpty($pem);

        $path = storage_path('framework/testing-fcm-service-account.json');
        file_put_contents($path, json_encode([
            'type' => 'service_account',
            'project_id' => 'kuy-go-project',
            'client_email' => 'firebase-adminsdk@kuy-go-project.iam.gserviceaccount.com',
            'private_key' => $pem,
        ]));
        $this->beforeApplicationDestroyed(fn () => @unlink($path));

        return $path;
    }

    public function test_device_token_registration_upserts(): void
    {
        $this->withHeaders($this->auth())
            ->postJson('/api/device-tokens', [
                'token' => 'fcm-token-abc',
                'platform' => 'android',
                'role' => 'passenger',
            ])
            ->assertOk()
            ->assertJsonPath('data.token', 'fcm-token-abc')
            ->assertJsonPath('data.role', 'passenger');

        $this->withHeaders($this->auth())
            ->postJson('/api/device-tokens', [
                'token' => 'fcm-token-abc',
                'platform' => 'android',
                'role' => 'driver',
                'email' => 'driver@example.com',
            ])
            ->assertOk()
            ->assertJsonPath('data.role', 'driver')
            ->assertJsonPath('data.email', 'driver@example.com');

        $this->assertSame(1, DeviceToken::count());
        $this->assertDatabaseHas('device_tokens', [
            'token' => 'fcm-token-abc',
            'role' => 'driver',
            'email' => 'driver@example.com',
        ]);
    }

    public function test_fcm_is_simulated_when_service_account_missing(): void
    {
        config(['services.firebase.service_account' => storage_path('app/firebase/__missing__.json')]);
        DeviceToken::create(['token' => 'driver-token-1', 'role' => 'driver']);

        $service = app(FcmService::class);
        $this->assertFalse($service->isConfigured());

        $result = $service->sendToRole('driver', 'Judul', 'Isi');
        $this->assertTrue($result['simulated']);
        $this->assertSame(0, $result['sent']);

        Http::fake();
        $passenger = Passenger::create(['name' => 'Taki', 'email' => 'taki@example.com']);

        $this->withHeaders($this->auth())
            ->postJson('/api/orders', [
                'passenger_id' => $passenger->id,
                'pickup_address' => 'Unimal',
                'destination_address' => 'Ayam Celup',
                'fare' => 12000,
            ])
            ->assertCreated()
            ->assertJsonPath('success', true);

        Http::assertNothingSent();
    }

    public function test_fcm_sends_http_v1_when_service_account_configured(): void
    {
        config(['services.firebase.service_account' => $this->makeServiceAccountFile()]);
        Http::fake([
            'oauth2.googleapis.com/token' => Http::response(['access_token' => 'fake-access-token', 'expires_in' => 3600]),
            'fcm.googleapis.com/v1/projects/*' => Http::response(['name' => 'projects/kuy-go-project/messages/1']),
        ]);
        DeviceToken::create(['token' => 'driver-token-2', 'role' => 'driver']);

        $service = app(FcmService::class);
        $this->assertTrue($service->isConfigured());

        $result = $service->sendToRole('driver', 'Order Baru', 'Ada pesanan masuk', ['order_id' => '1']);
        $this->assertFalse($result['simulated']);
        $this->assertSame(1, $result['sent']);
        $this->assertSame(0, $result['failed']);

        Http::assertSent(function (HttpRequest $request) {
            return str_contains($request->url(), 'fcm.googleapis.com/v1/projects/kuy-go-project/messages:send')
                && $request->hasHeader('Authorization', 'Bearer fake-access-token')
                && $request['message']['token'] === 'driver-token-2'
                && $request['message']['notification']['title'] === 'Order Baru'
                && $request['message']['data']['order_id'] === '1';
        });
    }

    public function test_order_creation_and_status_update_trigger_push_when_configured(): void
    {
        config(['services.firebase.service_account' => $this->makeServiceAccountFile()]);
        Http::fake([
            'oauth2.googleapis.com/token' => Http::response(['access_token' => 'fake-access-token', 'expires_in' => 3600]),
            'fcm.googleapis.com/v1/projects/*' => Http::response(['name' => 'projects/kuy-go-project/messages/1']),
        ]);

        DeviceToken::create(['token' => 'passenger-token-1', 'role' => 'passenger']);
        DeviceToken::create(['token' => 'driver-token-3', 'role' => 'driver']);
        $passenger = Passenger::create(['name' => 'Taki', 'email' => 'taki@example.com']);

        $response = $this->withHeaders($this->auth())
            ->postJson('/api/orders', [
                'passenger_id' => $passenger->id,
                'pickup_address' => 'Unimal',
                'destination_address' => 'Ayam Celup',
                'fare' => 12000,
            ])
            ->assertCreated();

        $orderId = $response->json('data.id');

        Http::assertSent(function (HttpRequest $request) {
            return str_contains($request->url(), 'messages:send')
                && ($request['message']['token'] ?? null) === 'driver-token-3'
                && $request['message']['notification']['title'] === 'Order Baru KuyGo';
        });

        $this->withHeaders($this->auth())
            ->patchJson("/api/orders/{$orderId}", ['status' => 'accepted'])
            ->assertOk()
            ->assertJsonPath('data.status', 'accepted');

        Http::assertSent(function (HttpRequest $request) {
            return str_contains($request->url(), 'messages:send')
                && ($request['message']['token'] ?? null) === 'passenger-token-1'
                && $request['message']['notification']['title'] === 'Status Pesanan Diperbarui'
                && $request['message']['data']['status'] === 'accepted';
        });
    }
}
