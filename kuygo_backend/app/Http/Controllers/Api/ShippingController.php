<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\RajaOngkirService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ShippingController extends Controller
{
    public function rates(Request $request, RajaOngkirService $rajaOngkir): JsonResponse
    {
        $data = $request->validate([
            'origin' => ['required', 'string', 'max:100'],
            'destination' => ['required', 'string', 'max:100'],
            'weight' => ['nullable', 'integer', 'min:100', 'max:50000'],
            'courier' => ['nullable', 'string', 'in:jne,jnt,sicepat,anteraja,pos'],
        ]);

        $weight = (int) ($data['weight'] ?? 1000);
        $couriers = isset($data['courier'])
            ? [$data['courier']]
            : ['jne', 'jnt', 'sicepat', 'anteraja'];

        $rates = [];
        $simulated = true;

        if ($rajaOngkir->isConfigured()) {
            try {
                $origins = $rajaOngkir->searchDestination($data['origin']);
                $destinations = $rajaOngkir->searchDestination($data['destination']);
                $originId = $origins[0]['id'] ?? null;
                $destinationId = $destinations[0]['id'] ?? null;

                if ($originId && $destinationId) {
                    $fetched = [];
                    foreach ($couriers as $courier) {
                        foreach ($rajaOngkir->calculateCost((int) $originId, (int) $destinationId, $weight, $courier) as $row) {
                            $fetched[] = [
                                'courier' => $courier,
                                'courier_name' => strtoupper($courier),
                                'service' => (string) ($row['service'] ?? ''),
                                'description' => (string) ($row['description'] ?? ''),
                                'cost' => (int) ($row['cost'] ?? 0),
                                'etd' => (string) ($row['etd'] ?? ''),
                            ];
                        }
                    }
                    if (! empty($fetched)) {
                        $rates = $fetched;
                        $simulated = false;
                    }
                }
            } catch (\Throwable $e) {
                report($e);
            }
        }

        if (empty($rates)) {
            $rates = $rajaOngkir->simulatedRates($weight, $couriers);
        }

        return response()->json([
            'success' => true,
            'data' => [
                'simulated' => $simulated,
                'origin' => $data['origin'],
                'destination' => $data['destination'],
                'weight' => $weight,
                'rates' => $rates,
            ],
        ]);
    }
}
