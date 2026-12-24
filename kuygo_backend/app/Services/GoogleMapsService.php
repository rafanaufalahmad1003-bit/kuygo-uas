<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;

class GoogleMapsService
{
    public function isConfigured(): bool
    {
        return filled(config('services.google_maps.api_key'));
    }

    /**
     * Geocoding Google Maps Platform -> daftar tempat dengan koordinat.
     */
    public function geocode(string $query): array
    {
        $response = Http::timeout(15)->get('https://maps.googleapis.com/maps/api/geocode/json', [
            'address' => $query,
            'key' => (string) config('services.google_maps.api_key'),
            'language' => 'id',
            'region' => 'id',
        ]);

        if (! $response->successful() || $response->json('status') !== 'OK') {
            return [];
        }

        $results = [];
        foreach ((array) $response->json('results', []) as $row) {
            $formatted = (string) ($row['formatted_address'] ?? '');
            $parts = array_map('trim', explode(',', $formatted));
            $results[] = [
                'place_id' => (string) ($row['place_id'] ?? ''),
                'title' => (string) ($row['name'] ?? ($parts[0] ?? $formatted)),
                'subtitle' => implode(', ', array_slice($parts, 1)),
                'latitude' => $row['geometry']['location']['lat'] ?? null,
                'longitude' => $row['geometry']['location']['lng'] ?? null,
            ];
        }

        return $results;
    }

    /**
     * Directions API -> jarak (km) dan durasi (menit) berkendara.
     */
    public function directions(float $originLat, float $originLng, float $destLat, float $destLng): ?array
    {
        $response = Http::timeout(15)->get('https://maps.googleapis.com/maps/api/directions/json', [
            'origin' => $originLat.','.$originLng,
            'destination' => $destLat.','.$destLng,
            'mode' => 'driving',
            'language' => 'id',
            'key' => (string) config('services.google_maps.api_key'),
        ]);

        if (! $response->successful() || $response->json('status') !== 'OK') {
            return null;
        }

        $leg = $response->json('routes.0.legs.0');
        if (! is_array($leg)) {
            return null;
        }

        return [
            'distance_km' => round(((float) ($leg['distance']['value'] ?? 0)) / 1000, 2),
            'duration_minutes' => (int) round(((float) ($leg['duration']['value'] ?? 0)) / 60),
            'start_address' => $leg['start_address'] ?? null,
            'end_address' => $leg['end_address'] ?? null,
        ];
    }
}
