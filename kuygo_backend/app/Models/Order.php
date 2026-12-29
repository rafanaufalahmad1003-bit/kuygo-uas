<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Order extends Model
{
    use HasFactory;

    protected $fillable = [
        'order_code',
        'passenger_id',
        'driver_id',
        'pickup_address',
        'destination_address',
        'ride_type',
        'distance_km',
        'duration_minutes',
        'fare',
        'payment_method',
        'payment_status',
        'status',
        'ordered_at',
    ];

    protected $casts = [
        'ordered_at' => 'datetime',
        'distance_km' => 'decimal:2',
    ];

    public const STATUS_META = [
        'pending' => ['label' => 'Menunggu Driver', 'badge' => 'amber'],
        'accepted' => ['label' => 'Mulai Perjalanan', 'badge' => 'blue'],
        'on_trip' => ['label' => 'Di Perjalanan', 'badge' => 'blue'],
        'arrived' => ['label' => 'Sampai Tujuan', 'badge' => 'teal'],
        'completed' => ['label' => 'Selesai', 'badge' => 'green'],
        'cancelled' => ['label' => 'Dibatalkan', 'badge' => 'red'],
    ];

    public function statusLabel(): string
    {
        return self::statusLabelFor($this->status);
    }

    public function statusBadge(): string
    {
        return self::statusBadgeFor($this->status);
    }

    public static function statusLabelFor(?string $status): string
    {
        return self::STATUS_META[$status]['label'] ?? ucfirst((string) $status);
    }

    public static function statusBadgeFor(?string $status): string
    {
        return self::STATUS_META[$status]['badge'] ?? 'grey';
    }

    public function passenger(): BelongsTo
    {
        return $this->belongsTo(Passenger::class);
    }

    public function driver(): BelongsTo
    {
        return $this->belongsTo(Driver::class);
    }

    public function payments(): HasMany
    {
        return $this->hasMany(Payment::class);
    }
}
