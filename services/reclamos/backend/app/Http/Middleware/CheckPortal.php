<?php

namespace App\Http\Middleware;

use App\Models\Cliente;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class CheckPortal
{
    public function handle(Request $request, Closure $next, string $portal): Response
    {
        $user = $request->user();

        if (!$user) {
            return response()->json([
                'status' => 'error',
                'message' => 'No autenticado.',
            ], 401);
        }

        $isClient = $user instanceof Cliente;
        $isAllowed = match ($portal) {
            'cliente' => $isClient,
            'interno' => !$isClient,
            default => false,
        };

        if (!$isAllowed) {
            return response()->json([
                'status' => 'error',
                'message' => $portal === 'cliente'
                    ? 'La Sucursal Virtual es exclusiva para Clientes.'
                    : 'El panel interno es exclusivo para personal autorizado.',
                'portal_actual' => $isClient ? 'sucursal_virtual' : 'gestion_interna',
            ], 403);
        }

        return $next($request);
    }
}
