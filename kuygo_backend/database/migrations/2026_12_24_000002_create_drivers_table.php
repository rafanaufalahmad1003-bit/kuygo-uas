<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('drivers', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('email')->unique();
            $table->string('phone', 30)->nullable();
            $table->text('address')->nullable();
            $table->date('birth_date')->nullable();
            $table->string('vehicle_category', 20)->default('Motor');
            $table->string('vehicle_brand')->nullable();
            $table->string('plate_number', 20)->nullable();
            $table->string('stnk_number', 50)->nullable();
            $table->string('sim_number', 50)->nullable();
            $table->string('vehicle_photo_url')->nullable();
            $table->string('stnk_photo_url')->nullable();
            $table->string('sim_photo_url')->nullable();
            $table->enum('status', ['pending', 'approved', 'suspended'])->default('pending');
            $table->boolean('is_online')->default(false);
            $table->decimal('rating', 3, 1)->default(5.0);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('drivers');
    }
};
