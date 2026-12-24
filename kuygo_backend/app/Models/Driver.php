<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Driver extends Model
{
    use HasFactory;

    protected $fillable = [
        'name',
        'email',
        'phone',
        'address',
        'birth_date',
        'vehicle_category',
        'vehicle_brand',
        'plate_number',
        'stnk_number',
        'sim_number',
        'vehicle_photo_url',
        'stnk_photo_url',
        'sim_photo_url',
        'status',
        'is_online',
        'latitude',
        'longitude',
        'rating',
    ];

    protected $casts = [
        'birth_date' => 'date',
        'is_online' => 'boolean',
        'latitude' => 'float',
        'longitude' => 'float',
        'rating' => 'decimal:1',
    ];

    public function orders(): HasMany
    {
        return $this->hasMany(Order::class);
    }
}
