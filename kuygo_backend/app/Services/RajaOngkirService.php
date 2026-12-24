<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;

class RajaOngkirService
{
    public function isConfigured(): bool
    {
        return filled(config('services.rajaongkir.api_key'));
    }

    private function baseUrl(): string
    {
        return rtrim((string) config('services.rajaongkir.base_url'), '/');
    }

    private function headers(): array
    {
        return [
            'key' => (string) config('services.rajaongkir.api_key'),
            'Accept' => 'application/json',
        ];
    }

    /**
     * Cari ID tujuan domestik (Komerce/RajaOngkir v1).
     */
    public function searchDestination(string $query): array
    {
        $response = Http::withHeaders($this->headers())
            ->timeout(15)
            ->get($this->baseUrl().'/destination/domestic-destination', [
                'search' => $query,
                'limit' => 5,
            ]);

        if (! $response->successful()) {
            return [];
        }

        $data = $response->json('data');

        return is_array($data) ? $data : [];
    }

    /**
     * Hitung ongkir untuk satu kurir.
     */
    public function calculateCost(int $originId, int $destinationId, int $weight, string $courier): array
    {
        $response = Http::withHeaders($this->headers())
            ->asForm()
            ->timeout(15)
            ->post($this->baseUrl().'/calculate/domestic-cost', [
                'origin' => $originId,
                'destination' => $destinationId,
                'weight' => $weight,
                'courier' => $courier,
            ]);

        if (! $response->successful()) {
            return [];
        }

        $data = $response->json('data');

        return is_array($data) ? $data : [];
    }

    /**
     * Tarif simulasi lokal saat RAJAONGKIR_API_KEY belum diisi.
     */
    public function simulatedRates(int $weight, array $couriers): array
    {
        $kg = max(1, (int) ceil($weight / 1000));

        $catalog = [
            'jne' => [
                'name' => 'JNE',
                'services' => [
                    ['service' => 'OKE', 'description' => 'Ongkos Kirim Ekonomis', 'base' => 9000, 'extra' => 4000, 'etd' => '4-5 hari'],
                    ['service' => 'REG', 'description' => 'Layanan Reguler', 'base' => 11000, 'extra' => 5000, 'etd' => '2-3 hari'],
                ],
            ],
            'jnt' => [
                'name' => 'J&T Express',
                'services' => [
                    ['service' => 'EZ', 'description' => 'Reguler', 'base' => 10000, 'extra' => 4500, 'etd' => '2-4 hari'],
                ],
            ],
            'sicepat' => [
                'name' => 'SiCepat',
                'services' => [
                    ['service' => 'REG', 'description' => 'SiCepat REG', 'base' => 10500, 'extra' => 4500, 'etd' => '2-3 hari'],
                    ['service' => 'BEST', 'description' => 'Besok Sampai Tujuan', 'base' => 15000, 'extra' => 6000, 'etd' => '1 hari'],
                ],
            ],
            'anteraja' => [
                'name' => 'AnterAja',
                'services' => [
                    ['service' => 'REG', 'description' => 'AnterAja Reguler', 'base' => 9500, 'extra' => 4000, 'etd' => '2-4 hari'],
                ],
            ],
            'pos' => [
                'name' => 'POS Indonesia',
                'services' => [
                    ['service' => 'Kilat Khusus', 'description' => 'Pos Kilat Khusus', 'base' => 10000, 'extra' => 4500, 'etd' => '3-5 hari'],
                ],
            ],
        ];

        $rates = [];
        foreach ($couriers as $courier) {
            $entry = $catalog[$courier] ?? null;
            if (! $entry) {
                continue;
            }
            foreach ($entry['services'] as $service) {
                $rates[] = [
                    'courier' => $courier,
                    'courier_name' => $entry['name'],
                    'service' => $service['service'],
                    'description' => $service['description'],
                    'cost' => $service['base'] + ($kg - 1) * $service['extra'],
                    'etd' => $service['etd'],
                ];
            }
        }

        return $rates;
    }
}
