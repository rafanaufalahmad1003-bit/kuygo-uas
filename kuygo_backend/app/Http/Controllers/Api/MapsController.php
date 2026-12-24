<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\GoogleMapsService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;

class MapsController extends Controller
{
    public function places(Request $request, GoogleMapsService $googleMaps): JsonResponse
    {
        $data = $request->validate([
            'q' => ['required', 'string', 'max:120'],
        ]);

        $query = trim($data['q']);
        $places = [];
        $source = 'google';

        if ($googleMaps->isConfigured()) {
            $places = $googleMaps->geocode($query);
        }

        if (empty($places)) {
            $source = 'osm';
            $places = $this->nominatim($query);
        }

        return response()->json([
            'success' => true,
            'data' => [
                'source' => $source,
                'places' => $places,
            ],
        ]);
    }

    public function directions(Request $request, GoogleMapsService $googleMaps): JsonResponse
    {
        $data = $request->validate([
            'origin_lat' => ['required', 'numeric', 'between:-90,90'],
            'origin_lng' => ['required', 'numeric', 'between:-180,180'],
            'destination_lat' => ['required', 'numeric', 'between:-90,90'],
            'destination_lng' => ['required', 'numeric', 'between:-180,180'],
        ]);

        $originLat = (float) $data['origin_lat'];
        $originLng = (float) $data['origin_lng'];
        $destLat = (float) $data['destination_lat'];
        $destLng = (float) $data['destination_lng'];

        if ($googleMaps->isConfigured()) {
            $route = $googleMaps->directions($originLat, $originLng, $destLat, $destLng);
            if ($route !== null) {
                return response()->json([
                    'success' => true,
                    'data' => array_merge($route, ['source' => 'google']),
                ]);
            }
        }

        $km = $this->haversineKm($originLat, $originLng, $destLat, $destLng) * 1.3;
        $km = round($km, 2);

        return response()->json([
            'success' => true,
            'data' => [
                'distance_km' => $km,
                'duration_minutes' => max(3, (int) round($km / 25 * 60)),
                'start_address' => null,
                'end_address' => null,
                'source' => 'estimate',
            ],
        ]);
    }

    private function nominatim(string $query): array
    {
        try {
            $response = Http::withHeaders(['User-Agent' => 'KuyGo_Backend/1.0'])
                ->timeout(10)
                ->get('https://nominatim.openstreetmap.org/search', [
                    'q' => $query,
                    'format' => 'json',
                    'addressdetails' => 1,
                    'countrycodes' => 'id',
                    'limit' => 8,
                ]);

            if (! $response->successful()) {
                return [];
            }

            $places = [];
            foreach ((array) $response->json() as $row) {
                $display = (string) ($row['display_name'] ?? '');
                $parts = array_map('trim', explode(',', $display));
                $places[] = [
                    'place_id' => (string) ($row['place_id'] ?? ''),
                    'title' => $parts[0] ?? $display,
                    'subtitle' => implode(', ', array_slice($parts, 1)),
                    'latitude' => isset($row['lat']) ? (float) $row['lat'] : null,
                    'longitude' => isset($row['lon']) ? (float) $row['lon'] : null,
                ];
            }

            return $places;
        } catch (\Throwable $e) {
            report($e);

            return [];
        }
    }

    private function haversineKm(float $lat1, float $lng1, float $lat2, float $lng2): float
    {
        $earth = 6371.0;
        $dLat = deg2rad($lat2 - $lat1);
        $dLng = deg2rad($lng2 - $lng1);
        $a = sin($dLat / 2) ** 2
            + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin($dLng / 2) ** 2;

        return $earth * 2 * atan2(sqrt($a), sqrt(1 - $a));
    }
}
