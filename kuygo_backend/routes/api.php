<?php

use App\Http\Controllers\Api\DriverController;
use App\Http\Controllers\Api\MapsController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\OrderController;
use App\Http\Controllers\Api\PassengerController;
use App\Http\Controllers\Api\PaymentController;
use App\Http\Controllers\Api\ShippingController;
use App\Http\Controllers\Api\StatsController;
use App\Http\Middleware\ApiToken;
use Illuminate\Support\Facades\Route;

// Webhook Midtrans (dipanggil server Midtrans, diautentikasi lewat signature_key).
Route::post('/payments/midtrans/notification', [PaymentController::class, 'midtransNotification']);

Route::middleware(ApiToken::class)->group(function () {
    Route::get('/stats', [StatsController::class, 'index']);

    Route::apiResource('passengers', PassengerController::class);
    Route::apiResource('drivers', DriverController::class);
    Route::post('/driver-documents', [DriverController::class, 'uploadDocument']);
    Route::apiResource('orders', OrderController::class);

    Route::post('/orders/{order}/payments/snap', [PaymentController::class, 'createSnap']);
    Route::post('/orders/{order}/payments/sync', [PaymentController::class, 'syncStatus']);

    Route::post('/shipping/rates', [ShippingController::class, 'rates']);

    Route::get('/maps/places', [MapsController::class, 'places']);
    Route::get('/maps/directions', [MapsController::class, 'directions']);

    Route::post('/device-tokens', [NotificationController::class, 'store']);
});
