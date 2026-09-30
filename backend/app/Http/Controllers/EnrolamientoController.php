<?php

namespace App\Http\Controllers;

use App\Models\Cliente;
use App\Models\Cuenta;
use App\Models\Medidor;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Database\QueryException;

class EnrolamientoController extends Controller
{
    public function store(Request $request)
    {
        $validated = $request->validate([
            'rut' => 'required|string|max:20',
            'nombre' => 'required|string|max:100',
            'apellido_paterno' => 'required|string|max:100',
            'apellido_materno' => 'required|string|max:100',
            'email' => 'required|email|max:150',
            'password' => 'required|string|min:8|confirmed',
            'telefono' => 'required|string|max:30',
            'direccion' => 'required|string|max:200',
            'comuna' => 'required|string|max:100',
            'direccion_servicio' => 'required|string|max:200',
            'comuna_servicio' => 'required|string|max:100',
            'tipo_servicio' => 'required|in:Residencial,Comercial,Industrial',
            'numero_factibilidad' => 'required|string|max:100',
            'proyecto_aprobado' => 'required|string|max:150',
            'numero_aprobacion' => 'required|string|max:100',
            'fecha_aprobacion' => 'required|date',
            'observacion_enrolamiento' => 'nullable|string|max:1000',
            'numero_serie' => 'required|string|max:100',
            'marca' => 'required|string|max:100',
            'modelo' => 'required|string|max:100',
            'tipo_medidor' => 'required|string|max:100',
            'fecha_instalacion' => 'required|date',
            'lectura_inicial' => 'required|numeric|min:0',
        ]);

        $rut = strtoupper(str_replace(['.', ' '], '', $validated['rut']));

        if (Cliente::where('rut', $rut)->exists()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Ya existe un cliente registrado con ese RUT.',
                'field' => 'rut',
            ], 422);
        }

        if (Cliente::where('email', $validated['email'])->exists()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Ya existe un cliente registrado con ese correo electrónico.',
                'field' => 'email',
            ], 422);
        }

        try {
            $data = DB::transaction(function () use ($validated, $rut) {
                $cliente = Cliente::create([
                    'rut' => $rut,
                    'nombre' => $validated['nombre'],
                    'apellido_paterno' => $validated['apellido_paterno'],
                    'apellido_materno' => $validated['apellido_materno'],
                    'email' => $validated['email'],
                    'password' => Hash::make($validated['password']),
                    'telefono' => $validated['telefono'],
                    'direccion' => $validated['direccion'],
                    'comuna' => $validated['comuna'],
                    'estado' => true,
                    'fecha_registro' => now(),
                ]);

                $lastAccountId = Cuenta::orderByDesc('id')->lockForUpdate()->value('id');
                $nextAccountId = ((int) $lastAccountId) + 1;
                $cuenta = Cuenta::create([
                    'cliente_id' => $cliente->id,
                    'numero_cuenta' => 'CTA-' . str_pad((string) $nextAccountId, 6, '0', STR_PAD_LEFT),
                    'direccion_servicio' => $validated['direccion_servicio'],
                    'comuna' => $validated['comuna_servicio'],
                    'tipo_servicio' => $validated['tipo_servicio'],
                    'numero_factibilidad' => $validated['numero_factibilidad'],
                    'proyecto_aprobado' => $validated['proyecto_aprobado'],
                    'numero_aprobacion' => $validated['numero_aprobacion'],
                    'fecha_aprobacion' => $validated['fecha_aprobacion'],
                    'observacion_enrolamiento' => $validated['observacion_enrolamiento'] ?? null,
                    'saldo_actual' => 0,
                    'saldo_vencido' => 0,
                    'estado' => 'Activa',
                    'fecha_alta' => now()->toDateString(),
                ]);

                $medidor = Medidor::create([
                    'cuenta_id' => $cuenta->id,
                    'numero_serie' => $validated['numero_serie'],
                    'marca' => $validated['marca'],
                    'modelo' => $validated['modelo'],
                    'tipo' => $validated['tipo_medidor'],
                    'estado' => 'Operativo',
                    'fecha_instalacion' => $validated['fecha_instalacion'],
                    'lectura_inicial' => $validated['lectura_inicial'],
                    'lectura_actual' => $validated['lectura_inicial'],
                ]);

                return compact('cliente', 'cuenta', 'medidor');
            });

            return response()->json([
                'status' => 'success',
                'message' => 'Cliente, cuenta y medidor enrolados correctamente.',
                'data' => [
                    'cliente' => $data['cliente'],
                    'cuenta' => $data['cuenta']->load('cliente'),
                    'medidor' => $data['medidor'],
                ],
            ], 201);
        } catch (QueryException $exception) {
            return response()->json([
                'status' => 'error',
                'message' => 'No fue posible completar el enrolamiento. Verifica que el RUT, correo y número de medidor sean únicos.',
            ], 422);
        } catch (\Throwable $exception) {
            report($exception);

            return response()->json([
                'status' => 'error',
                'message' => 'No fue posible completar el enrolamiento.',
            ], 500);
        }
    }
}
