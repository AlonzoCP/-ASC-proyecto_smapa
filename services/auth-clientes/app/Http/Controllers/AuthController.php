<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
use App\Models\User;
use App\Models\Cliente;

class AuthController extends Controller
{
    /**
     * Autenticación mediante JWT para usuarios internos.
     */
    public function login(Request $request)
    {
        $credentials = $request->validate([
            'email' => 'required|email',
            'password' => 'required|string',
        ]);

        if (!$token = auth('api')->attempt($credentials)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Credenciales inválidas.',
            ], 401);
        }

        return response()->json([
            'status' => 'success',
            'access_token' => $token,
            'token_type' => 'Bearer',
        ]);
    }

    /**
     * Autenticación general (acepta Email o RUT tanto para personal interno como clientes).
     */
    public function apiLogin(Request $request)
    {
        $request->validate([
            'identificador' => 'nullable|string',
            'email'         => 'nullable|string',
            'rut'           => 'nullable|string',
            'password'      => 'required|string',
        ]);

        $login = $request->identificador ?? $request->email ?? $request->rut;

        if (!$login) {
            return response()->json([
                'status' => 'error',
                'message' => 'Debe ingresar un RUT o correo electrónico.'
            ], 422);
        }

        // 1. Intentar autenticar como Cliente de Sucursal Virtual (por RUT o Email)
        $cleanRut = str_replace(['.', ' '], '', trim($login));
        $cliente = Cliente::where('email', trim($login))
            ->orWhere('rut', trim($login))
            ->orWhere('rut', $cleanRut)
            ->first();

        if ($cliente && Hash::check($request->password, $cliente->password)) {
            if (!$cliente->estado) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Tu cuenta de cliente se encuentra suspendida o inactiva.'
                ], 403);
            }

            $token = $cliente->createToken('cliente_auth_token')->plainTextToken;

            return response()->json([
                'status' => 'success',
                'message' => 'Autenticación exitosa en Sucursal Virtual',
                'access_token' => $token,
                'token_type' => 'Bearer',
                'portal' => 'sucursal_virtual',
                'user' => [
                    'id' => $cliente->id,
                    'rut' => $cliente->rut,
                    'nombre' => $cliente->nombre,
                    'apellido' => trim($cliente->apellido_paterno . ' ' . $cliente->apellido_materno),
                    'email' => $cliente->email,
                    'telefono' => $cliente->telefono,
                    'direccion' => $cliente->direccion,
                    'comuna' => $cliente->comuna,
                    'rol' => 'Cliente',
                    'departamento' => 'Sucursal Virtual',
                ]
            ], 200);
        }

        // 2. Intentar autenticar como Usuario Interno (Administrador o Trabajador)
        $user = User::where('email', trim($login))->first();

        if ($user && Hash::check($request->password, $user->password)) {
            if (!$user->estado) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Tu usuario se encuentra inactivo. Contacta al administrador.'
                ], 403);
            }

            $user->update(['ultimo_acceso' => now()]);
            $token = $user->createToken('auth_token')->plainTextToken;

            return response()->json([
                'status' => 'success',
                'message' => 'Autenticación exitosa en Panel Interno',
                'access_token' => $token,
                'token_type' => 'Bearer',
                'portal' => 'gestion_interna',
                'user' => [
                    'id' => $user->id,
                    'nombre' => $user->nombre,
                    'apellido' => $user->apellido,
                    'email' => $user->email,
                    'rol' => $user->rol,
                    'departamento' => $user->departamento,
                ]
            ], 200);
        }

        return response()->json([
            'status' => 'error',
            'message' => 'Las credenciales ingresadas son incorrectas.'
        ], 401);
    }

    /**
     * Autenticación exclusiva para Usuarios Internos.
     */
    public function internoLogin(Request $request)
    {
        $validated = $request->validate([
            'email' => 'required|email',
            'password' => 'required|string',
        ]);

        $user = User::where('email', $validated['email'])->first();

        if (!$user || !Hash::check($validated['password'], $user->password)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Credenciales inválidas para el Panel Interno.',
            ], 401);
        }

        if (!$user->estado) {
            return response()->json([
                'status' => 'error',
                'message' => 'Tu usuario se encuentra inactivo. Contacta al administrador.',
            ], 403);
        }

        if (!in_array($user->rol, ['Administrador', 'Trabajador'], true)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Este usuario no tiene acceso al Panel Interno.',
            ], 403);
        }

        $user->update(['ultimo_acceso' => now()]);
        $token = $user->createToken('interno_auth_token')->plainTextToken;

        return response()->json([
            'status' => 'success',
            'message' => 'Autenticación exitosa en Panel Interno',
            'access_token' => $token,
            'token_type' => 'Bearer',
            'portal' => 'gestion_interna',
            'user' => [
                'id' => $user->id,
                'nombre' => $user->nombre,
                'apellido' => $user->apellido,
                'email' => $user->email,
                'rol' => $user->rol,
                'departamento' => $user->departamento,
            ],
        ], 200);
    }

    /**
     * Login exclusivo para Clientes en Sucursal Virtual (RU 28).
     */
    public function clienteLogin(Request $request)
    {
        $request->validate([
            'identificador' => 'required|string', // RUT o Email
            'password'      => 'required|string',
        ]);

        $login = trim($request->identificador);
        $cleanRut = str_replace(['.', ' '], '', $login);

        $cliente = Cliente::where('email', $login)
            ->orWhere('rut', $login)
            ->orWhere('rut', $cleanRut)
            ->first();

        if (!$cliente || !Hash::check($request->password, $cliente->password)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Credenciales inválidas para Sucursal Virtual. Verifique su RUT o correo y contraseña.'
            ], 401);
        }

        if (!$cliente->estado) {
            return response()->json([
                'status' => 'error',
                'message' => 'Tu cuenta de cliente se encuentra suspendida o inactiva.'
            ], 403);
        }

        $token = $cliente->createToken('cliente_auth_token')->plainTextToken;

        return response()->json([
            'status' => 'success',
            'message' => 'Bienvenido a la Sucursal Virtual SMAPA',
            'access_token' => $token,
            'token_type' => 'Bearer',
            'portal' => 'sucursal_virtual',
            'user' => [
                'id' => $cliente->id,
                'rut' => $cliente->rut,
                'nombre' => $cliente->nombre,
                'apellido' => trim($cliente->apellido_paterno . ' ' . $cliente->apellido_materno),
                'email' => $cliente->email,
                'telefono' => $cliente->telefono,
                'direccion' => $cliente->direccion,
                'comuna' => $cliente->comuna,
                'rol' => 'Cliente',
                'departamento' => 'Sucursal Virtual',
            ]
        ], 200);
    }

    /**
     * Cierre de sesión y revocación de token.
     */
    public function logout(Request $request)
    {
        $user = $request->user();
        if ($user && $user->currentAccessToken()) {
            $user->currentAccessToken()->delete();
        }

        return response()->json([
            'status' => 'success',
            'message' => 'Sesión cerrada correctamente'
        ], 200);
    }

    /**
     * Perfil del usuario o cliente autenticado.
     */
    public function profile(Request $request)
    {
        $user = $request->user();

        if ($user instanceof Cliente) {
            $user->load(['cuentas.medidor']);
            return response()->json([
                'status' => 'success',
                'tipo' => 'Cliente',
                'data' => [
                    'id' => $user->id,
                    'rut' => $user->rut,
                    'nombre' => $user->nombre,
                    'apellido' => trim($user->apellido_paterno . ' ' . $user->apellido_materno),
                    'email' => $user->email,
                    'telefono' => $user->telefono,
                    'direccion' => $user->direccion,
                    'comuna' => $user->comuna,
                    'rol' => 'Cliente',
                    'cuentas' => $user->cuentas,
                ]
            ]);
        }

        return response()->json([
            'status' => 'success',
            'tipo' => 'UsuarioInterno',
            'data' => [
                'id' => $user->id,
                'nombre' => $user->nombre,
                'apellido' => $user->apellido,
                'email' => $user->email,
                'rol' => $user->rol,
                'departamento' => $user->departamento,
                'estado' => $user->estado,
                'ultimo_acceso' => $user->ultimo_acceso,
            ]
        ]);
    }

    public function updateProfile(Request $request)
    {
        $user = $request->user();

        if ($user instanceof Cliente) {
            $validated = $request->validate([
                'nombre' => 'required|string|max:100',
                'apellido_paterno' => 'required|string|max:100',
                'apellido_materno' => 'required|string|max:100',
                'email' => ['required', 'email', 'max:150', Rule::unique('clientes')->ignore($user->id)],
                'telefono' => 'required|string|max:30',
                'direccion' => 'required|string|max:200',
                'comuna' => 'required|string|max:100',
                'password' => 'nullable|string|min:8|confirmed',
            ]);
        } else {
            $validated = $request->validate([
                'nombre' => 'required|string|max:100',
                'apellido' => 'required|string|max:100',
                'email' => ['required', 'email', Rule::unique('users')->ignore($user->id)],
                'departamento' => 'required|string|max:100',
                'password' => 'nullable|string|min:8|confirmed',
            ]);
        }

        if (!empty($validated['password'])) {
            $validated['password'] = Hash::make($validated['password']);
        } else {
            unset($validated['password']);
        }

        $user->update($validated);

        return response()->json([
            'status' => 'success',
            'message' => 'Perfil actualizado correctamente.',
            'data' => $user->fresh(),
        ]);
    }
}