<?php

namespace Database\Seeders;

use App\Models\Driver;
use App\Models\Order;
use App\Models\Passenger;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        User::updateOrCreate(
            ['email' => 'admin@kuygo.id'],
            ['name' => 'Admin KuyGo', 'password' => Hash::make('admin12345')],
        );

        $passengers = collect([
            ['name' => 'Taki', 'email' => 'taki@kuygo.id', 'phone' => '081356767890', 'auth_provider' => 'email', 'status' => 'active'],
            ['name' => 'Cut Nyak Dhien', 'email' => 'cut@kuygo.id', 'phone' => '081234567801', 'auth_provider' => 'google', 'status' => 'active'],
            ['name' => 'Teuku Umar', 'email' => 'teuku@kuygo.id', 'phone' => '081234567802', 'auth_provider' => 'email', 'status' => 'active'],
            ['name' => 'Ratu Safiatuddin', 'email' => 'ratu@kuygo.id', 'phone' => '081234567803', 'auth_provider' => 'google', 'status' => 'active'],
            ['name' => 'Muhammad Daud', 'email' => 'daud@kuygo.id', 'phone' => '081234567804', 'auth_provider' => 'email', 'status' => 'suspended'],
            ['name' => 'Pocut Meurah Intan', 'email' => 'pocut@kuygo.id', 'phone' => '081234567805', 'auth_provider' => 'email', 'status' => 'active'],
        ])->map(fn ($data) => Passenger::updateOrCreate(['email' => $data['email']], $data));

        $drivers = collect([
            [
                'name' => 'Ahmad Rizky', 'email' => 'ahmad.driver@kuygo.id', 'phone' => '081234567811',
                'address' => 'Jl. Medan - Banda Aceh, Lhokseumawe', 'birth_date' => '1998-05-15',
                'vehicle_category' => 'Motor', 'vehicle_brand' => 'Honda Vario 150 (Hitam)',
                'plate_number' => 'BL 4567 KY', 'stnk_number' => '09876543/BL/2026', 'sim_number' => '1234-5678-9012',
                'status' => 'approved', 'is_online' => true, 'rating' => 4.9,
            ],
            [
                'name' => 'Siti Maimunah', 'email' => 'siti.driver@kuygo.id', 'phone' => '081234567812',
                'address' => 'Blang Pulo, Lhokseumawe', 'birth_date' => '1996-08-21',
                'vehicle_category' => 'Motor', 'vehicle_brand' => 'Yamaha NMAX 155', 'plate_number' => 'BL 7890 TR',
                'stnk_number' => '11223344/BL/2026', 'sim_number' => '2234-5678-9012',
                'status' => 'approved', 'is_online' => true, 'rating' => 4.8,
            ],
            [
                'name' => 'Muhammad Iqbal', 'email' => 'iqbal.driver@kuygo.id', 'phone' => '081234567813',
                'address' => 'Muara Satu, Lhokseumawe', 'birth_date' => '1994-01-10',
                'vehicle_category' => 'Mobil', 'vehicle_brand' => 'Toyota Avanza (Putih)', 'plate_number' => 'BL 1234 AB',
                'stnk_number' => '55667788/BL/2026', 'sim_number' => '3234-5678-9012',
                'status' => 'approved', 'is_online' => false, 'rating' => 4.7,
            ],
            [
                'name' => 'Rahmat Hidayat', 'email' => 'rahmat.driver@kuygo.id', 'phone' => '081234567814',
                'address' => 'Kampus Unimal, Bukit Indah', 'birth_date' => '1999-11-02',
                'vehicle_category' => 'Motor', 'vehicle_brand' => 'Honda Beat (Merah)', 'plate_number' => 'BL 5678 CD',
                'stnk_number' => '66778899/BL/2026', 'sim_number' => '4234-5678-9012',
                'status' => 'pending', 'is_online' => false, 'rating' => 5.0,
            ],
            [
                'name' => 'Bradpitt Sigma', 'email' => 'bradpitt.driver@kuygo.id', 'phone' => '081234567890',
                'address' => 'Jl. Medan - Banda Aceh, Blang Pulo, Lhokseumawe', 'birth_date' => '1998-05-15',
                'vehicle_category' => 'Motor', 'vehicle_brand' => 'Honda Vario 150 (Hitam)', 'plate_number' => 'BL 4567 KY',
                'stnk_number' => '09876543/BL/2026', 'sim_number' => '1234-5678-9012',
                'status' => 'approved', 'is_online' => true, 'rating' => 5.0,
            ],
        ])->map(fn ($data) => Driver::updateOrCreate(['email' => $data['email']], $data));

        $routes = [
            ['Universitas Malikussaleh', 'Ayam Celup, Jl. Iskandar Muda', 2.8, 12, 12000],
            ['Terminal Terminal Terpadu Lhokseumawe', 'Universitas Malikussaleh', 7.4, 20, 20000],
            ['Pasar Inpres Lhokseumawe', 'Pantai Rancong', 5.6, 16, 16000],
            ['RSUD Cut Meutia', 'Blang Pulo', 4.2, 14, 14000],
            ['Masjid Islamic Center', 'Krueng Cunda', 9.1, 25, 24000],
            ['Stadion Tunas Bangsa', 'Monumen RI Lhokseumawe', 6.3, 18, 18000],
        ];
        $statuses = ['completed', 'completed', 'completed', 'on_trip', 'accepted', 'pending', 'cancelled', 'completed', 'completed', 'accepted', 'completed', 'pending'];

        foreach ($statuses as $i => $status) {
            $route = $routes[$i % count($routes)];
            $passenger = $passengers[$i % $passengers->count()];
            $driver = $drivers[$i % 4];
            $paid = in_array($status, ['completed'], true);

            $order = Order::updateOrCreate(
                ['order_code' => sprintf('KYG-261224-%04d', $i + 1)],
                [
                    'passenger_id' => $passenger->id,
                    'driver_id' => in_array($status, ['pending', 'cancelled'], true) ? null : $driver->id,
                    'pickup_address' => $route[0],
                    'destination_address' => $route[1],
                    'ride_type' => $i % 2 === 0 ? 'KuyRide Motor' : 'KuyCar Mobil',
                    'distance_km' => $route[2],
                    'duration_minutes' => $route[3],
                    'fare' => $route[4],
                    'payment_method' => $i % 3 === 0 ? 'qris' : ($i % 3 === 1 ? 'e-wallet' : 'cash'),
                    'payment_status' => $paid ? 'paid' : 'unpaid',
                    'status' => $status,
                    'ordered_at' => now()->subHours(($i + 1) * 3),
                ],
            );

            if ($paid) {
                $order->payments()->updateOrCreate(
                    ['order_id' => $order->id, 'status' => 'paid'],
                    ['method' => $order->payment_method, 'amount' => $order->fare, 'paid_at' => $order->ordered_at],
                );
            }
        }
    }
}
