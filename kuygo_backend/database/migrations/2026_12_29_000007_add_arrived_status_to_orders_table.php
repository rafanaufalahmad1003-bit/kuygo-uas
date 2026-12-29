<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        $driver = DB::getDriverName();
        if (in_array($driver, ['mysql', 'mariadb'], true)) {
            DB::statement(
                "ALTER TABLE orders MODIFY COLUMN status ENUM('pending', 'accepted', 'on_trip', 'arrived', 'completed', 'cancelled') NOT NULL DEFAULT 'pending'"
            );
        }
    }

    public function down(): void
    {
        $driver = DB::getDriverName();
        if (in_array($driver, ['mysql', 'mariadb'], true)) {
            DB::table('orders')->where('status', 'arrived')->update(['status' => 'on_trip']);
            DB::statement(
                "ALTER TABLE orders MODIFY COLUMN status ENUM('pending', 'accepted', 'on_trip', 'completed', 'cancelled') NOT NULL DEFAULT 'pending'"
            );
        }
    }
};
