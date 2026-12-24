<?php

namespace App\Services;

use App\Models\DeviceToken;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * Pengirim push notification Firebase Cloud Messaging (HTTP v1).
 *
 * Aktif bila kredensial service account tersedia lewat FIREBASE_SERVICE_ACCOUNT
 * (path file JSON atau isi JSON) atau file default
 * storage/app/firebase/service-account.json. Bila belum ada, pengiriman
 * disimulasikan dan dicatat ke log agar alur aplikasi tetap berjalan.
 */
class FcmService
{
    private ?array $credentials = null;
    private ?string $accessToken = null;
    private int $accessTokenExpiresAt = 0;

    public function isConfigured(): bool
    {
        return $this->credentials() !== null;
    }

    /**
     * @return array{success: bool, simulated: bool, configured: bool, sent: int, failed: int}
     */
    public function sendToRole(string $role, string $title, string $body, array $data = []): array
    {
        $tokens = DeviceToken::query()->where('role', $role)->pluck('token')->all();

        return $this->sendToTokens($tokens, $title, $body, $data);
    }

    /**
     * @param  iterable<int, string>  $tokens
     * @return array{success: bool, simulated: bool, configured: bool, sent: int, failed: int}
     */
    public function sendToTokens(iterable $tokens, string $title, string $body, array $data = []): array
    {
        $tokens = array_values(array_unique(array_filter(
            array_map(fn ($t) => trim((string) $t), is_array($tokens) ? $tokens : iterator_to_array($tokens)),
            fn ($t) => $t !== ''
        )));

        if ($tokens === []) {
            return ['success' => true, 'simulated' => false, 'configured' => $this->isConfigured(), 'sent' => 0, 'failed' => 0];
        }

        if (! $this->isConfigured()) {
            Log::info('[KuyGo FCM] Simulasi notifikasi (service account belum dikonfigurasi)', [
                'title' => $title,
                'body' => $body,
                'data' => $data,
                'tokens' => count($tokens),
            ]);

            return ['success' => true, 'simulated' => true, 'configured' => false, 'sent' => 0, 'failed' => 0];
        }

        $accessToken = $this->accessToken();
        if ($accessToken === null) {
            return ['success' => false, 'simulated' => false, 'configured' => true, 'sent' => 0, 'failed' => count($tokens)];
        }

        $projectId = $this->credentials()['project_id'];
        $sent = 0;
        $failed = 0;

        foreach ($tokens as $token) {
            try {
                $response = Http::withToken($accessToken)
                    ->timeout(10)
                    ->post("https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send", [
                        'message' => [
                            'token' => $token,
                            'notification' => ['title' => $title, 'body' => $body],
                            'data' => array_map('strval', $data),
                        ],
                    ]);

                if ($response->successful()) {
                    $sent++;
                } else {
                    $failed++;
                    Log::warning('[KuyGo FCM] Gagal kirim', ['status' => $response->status(), 'body' => $response->body()]);
                }
            } catch (\Throwable $e) {
                $failed++;
                Log::warning('[KuyGo FCM] Error kirim: '.$e->getMessage());
            }
        }

        return ['success' => $failed === 0, 'simulated' => false, 'configured' => true, 'sent' => $sent, 'failed' => $failed];
    }

    private function credentials(): ?array
    {
        if ($this->credentials !== null) {
            return $this->credentials;
        }

        $raw = trim((string) config('services.firebase.service_account', ''));
        $json = null;

        if ($raw !== '') {
            if (str_starts_with($raw, '{')) {
                $json = $raw;
            } elseif (is_file($raw)) {
                $json = file_get_contents($raw) ?: null;
            }
        } else {
            $default = storage_path('app/firebase/service-account.json');
            if (is_file($default)) {
                $json = file_get_contents($default) ?: null;
            }
        }

        $data = $json ? json_decode($json, true) : null;
        if (! is_array($data) || empty($data['client_email']) || empty($data['private_key']) || empty($data['project_id'])) {
            return $this->credentials = null;
        }

        return $this->credentials = $data;
    }

    private function accessToken(): ?string
    {
        if ($this->accessToken !== null && time() < $this->accessTokenExpiresAt - 60) {
            return $this->accessToken;
        }

        try {
            $creds = $this->credentials();
            $now = time();
            $header = $this->base64UrlEncode(json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
            $claims = $this->base64UrlEncode(json_encode([
                'iss' => $creds['client_email'],
                'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
                'aud' => 'https://oauth2.googleapis.com/token',
                'iat' => $now,
                'exp' => $now + 3600,
            ]));
            $signingInput = $header.'.'.$claims;
            $signature = '';
            $privateKey = openssl_pkey_get_private($creds['private_key']);
            if ($privateKey === false || ! openssl_sign($signingInput, $signature, $privateKey, OPENSSL_ALGO_SHA256)) {
                return null;
            }
            $jwt = $signingInput.'.'.$this->base64UrlEncode($signature);

            $response = Http::asForm()->timeout(10)->post('https://oauth2.googleapis.com/token', [
                'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion' => $jwt,
            ]);

            if (! $response->successful() || ! $response->json('access_token')) {
                Log::warning('[KuyGo FCM] Gagal ambil access token', ['status' => $response->status()]);
                return null;
            }

            $this->accessToken = (string) $response->json('access_token');
            $this->accessTokenExpiresAt = $now + (int) ($response->json('expires_in') ?? 3600);

            return $this->accessToken;
        } catch (\Throwable $e) {
            Log::warning('[KuyGo FCM] Error access token: '.$e->getMessage());
            return null;
        }
    }

    private function base64UrlEncode(string $value): string
    {
        return rtrim(strtr(base64_encode($value), '+/', '-_'), '=');
    }
}
