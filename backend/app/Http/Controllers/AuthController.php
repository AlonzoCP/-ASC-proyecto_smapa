<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;
use App\Models\User;

class AuthController extends Controller
{
    public function apiLogin(Request $request)
    {
        $request->validate([
            'email' => 'required|email',
            'password' => 'required',
        ]);

        $user = User::where('email', $request->email)->first();

        // Validar credenciales
        if (!$user || !Hash::check($request->password, $user->password)) {
            return response()->json([
                'message' => 'Las credenciales ingresadas son incorrectas.'
            ], 401);
        }

        // Validar que la cuenta esté activa
        if (!$user->estado) {
            return response()->json([
                'message' => 'Tu usuario se encuentra inactivo. Contacta al administrador.'
            ], 403);
        }

        // Registrar la fecha/hora del último acceso
        $user->update([
            'ultimo_acceso' => now(),
        ]);

        // Generar Token de Sanctum
        $token = $user->createToken('auth_token')->plainTextToken;

        return response()->json([
            'status' => 'success',
            'message' => 'Autenticación exitosa',
            'access_token' => $token,
            'token_type' => 'Bearer',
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

    public function logout(Request $request)
    {
        // Revoca el token con el que se autenticó la petición
        $request->user()->currentAccessToken()->delete();

        return response()->json([
            'status' => 'success',
            'message' => 'Sesión cerrada correctamente'
        ], 200);
    }

    public function profile(Request $request)
    {
        return response()->json($request->user());
    }
}