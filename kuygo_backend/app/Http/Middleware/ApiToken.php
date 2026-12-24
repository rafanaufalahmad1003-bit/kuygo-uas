<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class ApiToken
{
    public function handle(Request $request, Closure $next): Response
    {
        $expected = (string) config('app.api_token', '');
        $given = (string) $request->header('X-API-KEY', '');

        if ($expected === '' || ! hash_equals($expected, $given)) {
            return response()->json([
                'success' => false,
                'message' => 'API token tidak valid. Sertakan header X-API-KEY.',
            ], 401);
        }

        return $next($request);
    }
}
