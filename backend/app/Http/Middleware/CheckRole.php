<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

use App\Models\Cliente;

class CheckRole
{
    public function handle(Request $request, Closure $next, ...$roles): Response
    {
        $user = $request->user();

        if (!$user) {
            return response()->json([
                'message' => 'No autenticado.'
            ], 401);
        }

        if (!$user->estado) {
            return response()->json([
                'message' => 'Tu usuario o cuenta se encuentra inactiva. Contacta a soporte SMAPA.'
            ], 403);
        }

        $rol = $user->rol ?? ($user instanceof Cliente ? 'Cliente' : null);

        if (!in_array($rol, $roles)) {
            $msg = 'No tienes permisos para acceder a este recurso.';
            if (in_array('Cliente', $roles) && $rol !== 'Cliente') {
                $msg = 'La Sucursal Virtual es un portal exclusivo para Clientes.';
            } elseif ($rol === 'Cliente' && !in_array('Cliente', $roles)) {
                $msg = 'Los clientes no tienen acceso al panel de gestión comercial y operacional interno.';
            }

            return response()->json([
                'status' => 'error',
                'message' => $msg,
                'rol_actual' => $rol,
            ], 403);
        }

        return $next($request);
    }
}