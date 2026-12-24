<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\DeviceToken;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NotificationController extends Controller
{
    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'token' => ['required', 'string', 'max:512'],
            'platform' => ['nullable', 'string', 'max:20'],
            'role' => ['nullable', 'in:passenger,driver'],
            'email' => ['nullable', 'email', 'max:255'],
        ]);

        $deviceToken = DeviceToken::updateOrCreate(
            ['token' => $data['token']],
            [
                'platform' => $data['platform'] ?? 'android',
                'role' => $data['role'] ?? 'passenger',
                'email' => $data['email'] ?? null,
            ]
        );

        return response()->json([
            'success' => true,
            'message' => 'Token perangkat tersimpan',
            'data' => $deviceToken,
        ]);
    }
}
