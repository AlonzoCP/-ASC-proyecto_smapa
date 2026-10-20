<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;

class PersonalController extends Controller
{
    /**
     * Listado del personal y usuarios internos del sistema SMAPA (exclusivo Administrador).
     */
    public function index(Request $request)
    {
        $query = User::query();

        if ($request->has('rol') && !empty($request->rol)) {
            $query->where('rol', $request->rol);
        }

        if ($request->has('search') && !empty($request->search)) {
            $search = $request->search;
            $query->where(function ($q) use ($search) {
                $q->where('nombre', 'LIKE', "%{$search}%")
                  ->orWhere('apellido', 'LIKE', "%{$search}%")
                  ->orWhere('email', 'LIKE', "%{$search}%")
                  ->orWhere('departamento', 'LIKE', "%{$search}%");
            });
        }

        $personal = $query->orderBy('nombre', 'asc')->paginate(15);

        return response()->json([
            'status' => 'success',
            'data' => $personal
        ], 200);
    }

    /**
     * Registrar un nuevo trabajador o usuario interno.
     */
    public function store(Request $request)
    {
        $validated = $request->validate([
            'nombre'       => 'required|string|max:100',
            'apellido'     => 'required|string|max:100',
            'email'        => 'required|email|unique:users,email',
            'password'     => 'required|string|min:6',
            'rol'          => ['required', Rule::in(['Administrador', 'Trabajador'])],
            'departamento' => 'required|string|max:100',
            'estado'       => 'nullable|boolean',
        ]);

        $user = User::create([
            'nombre'       => $validated['nombre'],
            'apellido'     => $validated['apellido'],
            'email'        => $validated['email'],
            'password'     => Hash::make($validated['password']),
            'rol'          => $validated['rol'],
            'departamento' => $validated['departamento'],
            'estado'       => $validated['estado'] ?? true,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => "Personal {$user->nombre} {$user->apellido} registrado exitosamente.",
            'data' => $user
        ], 201);
    }

    /**
     * Ver ficha de un trabajador.
     */
    public function show($id)
    {
        $user = User::find($id);
        if (!$user) {
            return response()->json(['status' => 'error', 'message' => 'Usuario no encontrado.'], 404);
        }

        return response()->json(['status' => 'success', 'data' => $user], 200);
    }

    /**
     * Actualizar datos del trabajador.
     */
    public function update(Request $request, $id)
    {
        $user = User::find($id);
        if (!$user) {
            return response()->json(['status' => 'error', 'message' => 'Usuario no encontrado.'], 404);
        }

        $validated = $request->validate([
            'nombre'       => 'required|string|max:100',
            'apellido'     => 'required|string|max:100',
            'email'        => ['required', 'email', Rule::unique('users')->ignore($user->id)],
            'password'     => 'nullable|string|min:6',
            'rol'          => ['required', Rule::in(['Administrador', 'Trabajador'])],
            'departamento' => 'required|string|max:100',
            'estado'       => 'required|boolean',
        ]);

        $dataToUpdate = [
            'nombre'       => $validated['nombre'],
            'apellido'     => $validated['apellido'],
            'email'        => $validated['email'],
            'rol'          => $validated['rol'],
            'departamento' => $validated['departamento'],
            'estado'       => $validated['estado'],
        ];

        if (!empty($validated['password'])) {
            $dataToUpdate['password'] = Hash::make($validated['password']);
        }

        $user->update($dataToUpdate);

        return response()->json([
            'status' => 'success',
            'message' => 'Datos del trabajador actualizados correctamente.',
            'data' => $user
        ], 200);
    }

    /**
     * Cambiar estado (Activar / Desactivar) o eliminar trabajador.
     */
    public function toggleEstado($id)
    {
        $user = User::find($id);
        if (!$user) {
            return response()->json(['status' => 'error', 'message' => 'Usuario no encontrado.'], 404);
        }

        $user->estado = !$user->estado;
        $user->save();

        $estadoStr = $user->estado ? 'activado' : 'desactivado';

        return response()->json([
            'status' => 'success',
            'message' => "El usuario {$user->nombre} {$user->apellido} ha sido {$estadoStr}.",
            'data' => $user
        ], 200);
    }

    public function destroy($id)
    {
        $user = User::find($id);
        if (!$user) {
            return response()->json(['status' => 'error', 'message' => 'Usuario no encontrado.'], 404);
        }

        // Desactivación lógica para preservar auditoría de tickets y lecturas
        $user->update(['estado' => false]);

        return response()->json([
            'status' => 'success',
            'message' => "Usuario desactivado del sistema correctamente."
        ], 200);
    }
}
