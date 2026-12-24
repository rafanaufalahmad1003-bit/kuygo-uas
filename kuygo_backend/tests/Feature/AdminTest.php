<?php

namespace Tests\Feature;

use App\Models\Driver;
use App\Models\Order;
use App\Models\Passenger;
use App\Models\Payment;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class AdminTest extends TestCase
{
    use RefreshDatabase;

    private function admin(): User
    {
        return User::create([
            'name' => 'Admin KuyGo',
            'email' => 'admin@kuygo.id',
            'password' => Hash::make('admin12345'),
        ]);
    }

    public function test_guest_is_redirected_to_login(): void
    {
        $this->get('/admin')->assertRedirect('/admin/login');
        $this->get('/admin/login')->assertOk()->assertSee('Kuy');
    }

    public function test_login_success_and_failure(): void
    {
        $admin = $this->admin();

        $this->post('/admin/login', ['email' => $admin->email, 'password' => 'salah'])
            ->assertSessionHasErrors('email');
        $this->assertGuest();

        $this->post('/admin/login', ['email' => $admin->email, 'password' => 'admin12345'])
            ->assertRedirect('/admin');
        $this->assertAuthenticatedAs($admin);
    }

    public function test_dashboard_shows_summary(): void
    {
        $admin = $this->admin();
        $passenger = Passenger::create(['name' => 'Taki', 'email' => 'taki@example.com']);
        $driver = Driver::create(['name' => 'Ahmad', 'email' => 'ahmad@example.com', 'status' => 'pending']);
        Order::create([
            'order_code' => 'KYG-TEST-0001',
            'passenger_id' => $passenger->id,
            'driver_id' => $driver->id,
            'pickup_address' => 'Unimal',
            'destination_address' => 'Ayam Celup',
            'fare' => 12000,
            'status' => 'pending',
        ]);

        $this->actingAs($admin)
            ->get('/admin')
            ->assertOk()
            ->assertSee('KYG-TEST-0001')
            ->assertSee('Taki');
    }

    public function test_admin_manages_passengers(): void
    {
        $admin = $this->admin();
        $passenger = Passenger::create(['name' => 'Taki', 'email' => 'taki@example.com']);

        $this->actingAs($admin)->get('/admin/passengers')->assertOk()->assertSee('Taki');

        $this->actingAs($admin)
            ->patch("/admin/passengers/{$passenger->id}/status", ['status' => 'suspended'])
            ->assertRedirect();
        $this->assertDatabaseHas('passengers', ['id' => $passenger->id, 'status' => 'suspended']);

        $this->actingAs($admin)->delete("/admin/passengers/{$passenger->id}")->assertRedirect();
        $this->assertDatabaseMissing('passengers', ['id' => $passenger->id]);
    }

    public function test_admin_manages_drivers(): void
    {
        $admin = $this->admin();
        $driver = Driver::create([
            'name' => 'Ahmad',
            'email' => 'ahmad@example.com',
            'status' => 'pending',
            'latitude' => 5.185,
            'longitude' => 97.151,
        ]);

        $this->actingAs($admin)->get('/admin/drivers')
            ->assertOk()
            ->assertSee('Ahmad')
            ->assertSee('Lokasi GPS')
            ->assertSee('5.18500')
            ->assertSee('97.15100');

        $this->actingAs($admin)
            ->patch("/admin/drivers/{$driver->id}/status", ['status' => 'approved'])
            ->assertRedirect();
        $this->assertDatabaseHas('drivers', ['id' => $driver->id, 'status' => 'approved']);

        $this->actingAs($admin)->delete("/admin/drivers/{$driver->id}")->assertRedirect();
        $this->assertDatabaseMissing('drivers', ['id' => $driver->id]);
    }

    public function test_admin_manages_orders(): void
    {
        $admin = $this->admin();
        $order = Order::create([
            'order_code' => 'KYG-TEST-0002',
            'pickup_address' => 'Unimal',
            'destination_address' => 'Ayam Celup',
            'fare' => 12000,
            'status' => 'pending',
        ]);

        $this->actingAs($admin)->get('/admin/orders')->assertOk()->assertSee('KYG-TEST-0002');

        $this->actingAs($admin)
            ->patch("/admin/orders/{$order->id}/status", ['status' => 'completed'])
            ->assertRedirect();
        $this->assertDatabaseHas('orders', ['id' => $order->id, 'status' => 'completed']);

        $this->actingAs($admin)->delete("/admin/orders/{$order->id}")->assertRedirect();
        $this->assertDatabaseMissing('orders', ['id' => $order->id]);
    }

    public function test_admin_payments_page_shows_transactions(): void
    {
        $admin = $this->admin();
        $passenger = Passenger::create(['name' => 'Taki', 'email' => 'taki@example.com']);
        $driver = Driver::create(['name' => 'Ahmad', 'email' => 'ahmad@example.com', 'status' => 'approved']);
        $order = Order::create([
            'order_code' => 'KYG-PAY-0001',
            'passenger_id' => $passenger->id,
            'driver_id' => $driver->id,
            'pickup_address' => 'Unimal',
            'destination_address' => 'Ayam Celup',
            'fare' => 15000,
            'status' => 'completed',
        ]);
        Payment::create([
            'order_id' => $order->id,
            'method' => 'qris',
            'amount' => 15000,
            'status' => 'paid',
            'paid_at' => now(),
        ]);

        $this->actingAs($admin)->get('/admin/payments')
            ->assertOk()
            ->assertSee('Pembayaran')
            ->assertSee('KYG-PAY-0001')
            ->assertSee('Taki')
            ->assertSee('qris')
            ->assertSee('15.000');
    }
}
