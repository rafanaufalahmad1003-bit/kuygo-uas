<?php

namespace Tests\Feature;

use App\Models\Driver;
use App\Models\Passenger;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class ApiTest extends TestCase
{
    use RefreshDatabase;

    private function auth(): array
    {
        return ['X-API-KEY' => 'test-api-token'];
    }

    public function test_api_requires_valid_token(): void
    {
        $this->getJson('/api/passengers')->assertStatus(401);
        $this->getJson('/api/passengers', ['X-API-KEY' => 'salah'])->assertStatus(401);
    }

    public function test_passenger_crud(): void
    {
        $create = $this->withHeaders($this->auth())->postJson('/api/passengers', [
            'name' => 'Taki',
            'email' => 'taki@example.com',
            'phone' => '081234567890',
        ]);

        $create->assertStatus(201)->assertJsonPath('data.name', 'Taki');
        $id = $create->json('data.id');

        $this->withHeaders($this->auth())
            ->getJson('/api/passengers?q=taki')
            ->assertOk()
            ->assertJsonCount(1, 'data');

        $this->withHeaders($this->auth())
            ->putJson("/api/passengers/{$id}", ['status' => 'suspended'])
            ->assertOk()
            ->assertJsonPath('data.status', 'suspended');

        $this->withHeaders($this->auth())
            ->getJson("/api/passengers/{$id}")
            ->assertOk()
            ->assertJsonPath('data.email', 'taki@example.com');

        $this->withHeaders($this->auth())
            ->deleteJson("/api/passengers/{$id}")
            ->assertOk();

        $this->assertDatabaseMissing('passengers', ['id' => $id]);
    }

    public function test_passenger_validation_rejects_duplicate_email(): void
    {
        Passenger::create(['name' => 'A', 'email' => 'a@example.com']);

        $this->withHeaders($this->auth())->postJson('/api/passengers', [
            'name' => 'B',
            'email' => 'a@example.com',
        ])->assertStatus(422);
    }

    public function test_driver_crud_and_status_filter(): void
    {
        $create = $this->withHeaders($this->auth())->postJson('/api/drivers', [
            'name' => 'Ahmad Rizky',
            'email' => 'ahmad@example.com',
            'vehicle_category' => 'Motor',
            'plate_number' => 'BL 4567 KY',
            'status' => 'pending',
        ]);

        $create->assertStatus(201)->assertJsonPath('data.status', 'pending');
        $id = $create->json('data.id');

        $this->withHeaders($this->auth())
            ->patchJson("/api/drivers/{$id}", [
                'status' => 'approved',
                'is_online' => true,
                'latitude' => 5.1801,
                'longitude' => 97.1424,
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'approved')
            ->assertJsonPath('data.is_online', true)
            ->assertJsonPath('data.latitude', 5.1801)
            ->assertJsonPath('data.longitude', 97.1424);

        $this->withHeaders($this->auth())
            ->patchJson("/api/drivers/{$id}", ['latitude' => 200])
            ->assertStatus(422);

        $this->withHeaders($this->auth())
            ->getJson('/api/drivers?status=approved')
            ->assertOk()
            ->assertJsonCount(1, 'data');

        $this->withHeaders($this->auth())->deleteJson("/api/drivers/{$id}")->assertOk();
        $this->assertDatabaseMissing('drivers', ['id' => $id]);
    }

    public function test_order_crud_creates_payment_when_paid(): void
    {
        $passenger = Passenger::create(['name' => 'Taki', 'email' => 'taki@example.com']);
        $driver = Driver::create(['name' => 'Ahmad', 'email' => 'ahmad@example.com', 'status' => 'approved']);

        $create = $this->withHeaders($this->auth())->postJson('/api/orders', [
            'passenger_id' => $passenger->id,
            'driver_id' => $driver->id,
            'pickup_address' => 'Universitas Malikussaleh',
            'destination_address' => 'Ayam Celup',
            'ride_type' => 'KuyRide Motor',
            'distance_km' => 2.8,
            'duration_minutes' => 12,
            'fare' => 12000,
            'payment_method' => 'qris',
            'payment_status' => 'paid',
            'status' => 'completed',
        ]);

        $create->assertStatus(201)
            ->assertJsonPath('data.status', 'completed')
            ->assertJsonPath('data.payments.0.status', 'paid');

        $id = $create->json('data.id');
        $this->assertNotEmpty($create->json('data.order_code'));

        $this->withHeaders($this->auth())
            ->patchJson("/api/orders/{$id}", ['status' => 'cancelled'])
            ->assertOk()
            ->assertJsonPath('data.status', 'cancelled');

        $this->assertDatabaseHas('payments', ['order_id' => $id, 'status' => 'paid']);

        $this->withHeaders($this->auth())->getJson('/api/orders?status=cancelled')->assertJsonCount(1, 'data');
        $this->withHeaders($this->auth())->getJson("/api/orders?passenger_id={$passenger->id}")->assertJsonCount(1, 'data');
        $this->withHeaders($this->auth())->getJson('/api/orders?passenger_id=99999')->assertJsonCount(0, 'data');

        $this->withHeaders($this->auth())->deleteJson("/api/orders/{$id}")->assertOk();
        $this->assertDatabaseMissing('orders', ['id' => $id]);
        $this->assertDatabaseMissing('payments', ['order_id' => $id]);
    }

    public function test_stats_endpoint(): void
    {
        Passenger::create(['name' => 'Taki', 'email' => 'taki@example.com']);
        Driver::create(['name' => 'Ahmad', 'email' => 'ahmad@example.com', 'status' => 'pending']);

        $this->withHeaders($this->auth())
            ->getJson('/api/stats')
            ->assertOk()
            ->assertJsonPath('data.passengers_total', 1)
            ->assertJsonPath('data.drivers_total', 1)
            ->assertJsonPath('data.drivers_pending', 1);
    }

    public function test_driver_document_upload(): void
    {
        Storage::fake('public');

        $response = $this->withHeaders($this->auth() + ['Accept' => 'application/json'])
            ->post('/api/driver-documents', [
                'type' => 'stnk',
                'file' => UploadedFile::fake()->create('stnk.jpg', 120, 'image/jpeg'),
            ]);

        $response->assertStatus(201)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.type', 'stnk');

        $path = $response->json('data.path');
        $this->assertStringStartsWith('driver-docs/', $path);
        $this->assertSame('/storage/'.$path, $response->json('data.url'));
        Storage::disk('public')->assertExists($path);
    }

    public function test_driver_document_upload_rejects_invalid_file_and_requires_token(): void
    {
        Storage::fake('public');

        $this->post('/api/driver-documents', [
            'type' => 'stnk',
            'file' => UploadedFile::fake()->create('stnk.jpg', 120, 'image/jpeg'),
        ])->assertStatus(401);

        $json = $this->auth() + ['Accept' => 'application/json'];

        $this->withHeaders($json)
            ->post('/api/driver-documents', [
                'type' => 'stnk',
                'file' => UploadedFile::fake()->create('catatan.txt', 10, 'text/plain'),
            ])
            ->assertStatus(422)
            ->assertJsonValidationErrors('file');

        $this->withHeaders($json)
            ->post('/api/driver-documents', [
                'type' => 'ktp',
                'file' => UploadedFile::fake()->create('stnk.jpg', 120, 'image/jpeg'),
            ])
            ->assertStatus(422)
            ->assertJsonValidationErrors('type');

        $this->assertSame([], Storage::disk('public')->allFiles());
    }
}
