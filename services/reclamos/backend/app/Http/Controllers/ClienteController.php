<?php

namespace App\Http\Controllers;

use App\Models\Cliente;
use App\Models\Cuenta;
use Illuminate\Http\Request;
use App\Http\Requests\VerifyClienteRequest;
use Illuminate\Validation\Rule;

class ClienteController extends Controller
{

    /**
     * RU 04: Buscar cliente o cuenta por RUT, número de cuenta o email.
     */
    public function buscar(Request $request)
    {
        $request->validate([
            'termino' => 'required|string|min:3',
        ]);

        $termino = $request->query('termino');

        // Búsqueda flexible por RUT, nombre o email en Cliente, o por Número de Cuenta
        $clientes = Cliente::with('cuentas.medidor')
            ->where('rut', 'LIKE', "%{$termino}%")
            ->orWhere('email', 'LIKE', "%{$termino}%")
            ->orWhere('nombre', 'LIKE', "%{$termino}%")
            ->orWhere('apellido_paterno', 'LIKE', "%{$termino}%")
            ->orWhereHas('cuentas', function ($query) use ($termino) {
                $query->where('numero_cuenta', 'LIKE', "%{$termino}%");
            })
            ->get();

        return response()->json([
            'status' => 'success',
            'data' => $clientes
        ], 200);
    }

    /**
     * RU 04: Verificar la exactitud de los datos proporcionados por el cliente.
     */
    public function verificar(Request $request)
    {
        $request->validate([
            'numero_cuenta' => 'required_without:rut|string',
            'rut'           => 'required_without:numero_cuenta|string',
            'nombre'        => 'nullable|string',
            'direccion'     => 'nullable|string',
        ]);

        // Buscar cuenta asociada o cliente
        $cuenta = null;
        if ($request->has('numero_cuenta')) {
            $cuenta = Cuenta::with('cliente')->where('numero_cuenta', $request->numero_cuenta)->first();
        }

        $cliente = $cuenta ? $cuenta->cliente : null;

        if (!$cliente && $request->has('rut')) {
            $cliente = Cliente::with('cuentas')->where('rut', $request->rut)->first();
        }

        if (!$cliente) {
            return response()->json([
                'status' => 'error',
                'verified' => false,
                'message' => 'No se encontró ningún cliente o cuenta con los datos proporcionados.'
            ], 444);
        }

        // Comparación y verificación de exactitud de datos
        $nombreCompleto = trim("{$cliente->nombre} {$cliente->apellido_paterno} {$cliente->apellido_materno}");
        
        $verificaciones = [
            'rut' => [
                'ingresado' => $request->rut,
                'registrado' => $cliente->rut,
                'valido' => strtolower(trim($request->rut ?? '')) === strtolower(trim($cliente->rut))
            ],
            'nombre' => [
                'ingresado' => $request->nombre,
                'registrado' => $nombreCompleto,
                'valido' => $request->has('nombre') 
                    ? (str_contains(strtolower($nombreCompleto), strtolower(trim($request->nombre))))
                    : true
            ],
            'direccion' => [
                'ingresado' => $request->direccion,
                'registrado' => $cuenta ? $cuenta->direccion_servicio : $cliente->direccion,
                'valido' => $request->has('direccion')
                    ? (str_contains(strtolower($cuenta ? $cuenta->direccion_servicio : $cliente->direccion), strtolower(trim($request->direccion))))
                    : true
            ]
        ];

        $esValido = $verificaciones['rut']['valido'] && $verificaciones['nombre']['valido'] && $verificaciones['direccion']['valido'];

        return response()->json([
            'status' => 'success',
            'verified' => $esValido,
            'message' => $esValido ? 'Identidad y datos confirmados correctamente.' : 'Existen discrepancias en los datos proporcionados.',
            'cliente' => $cliente,
            'cuenta_asociada' => $cuenta,
            'detalle_verificacion' => $verificaciones
        ], 200);
    }

    public function index()
    {
        return response()->json([
            'status' => 'success',
            'data' => Cliente::with('cuentas.medidor')->paginate(15),
        ]);
    }

    public function show($id)
    {
        $cliente = Cliente::with('cuentas.medidor')->find($id);
        if (!$cliente) return response()->json(['message' => 'Cliente no encontrado'], 404);
        return response()->json($cliente);
    }

    /**
     * Store a newly created resource in storage.
     */
    public function store(Request $request)
    {
        //
    }

    /**
     * Update the specified resource in storage.
     */
    public function update(Request $request, Cliente $cliente)
    {
        $validated = $request->validate([
            'nombre' => 'required|string|max:100',
            'apellido_paterno' => 'required|string|max:100',
            'apellido_materno' => 'required|string|max:100',
            'email' => ['required', 'email', 'max:150', Rule::unique('clientes')->ignore($cliente->id)],
            'telefono' => 'required|string|max:30',
            'direccion' => 'required|string|max:200',
            'comuna' => 'required|string|max:100',
            'estado' => 'nullable|boolean',
        ]);

        $cliente->update($validated);

        return response()->json([
            'status' => 'success',
            'message' => 'Información del cliente actualizada correctamente.',
            'data' => $cliente->fresh()->load('cuentas'),
        ]);
    }

    public function updateDetailed(Request $request, Cliente $cliente)
    {
        $validated = $request->validate([
            'nombre' => 'required|string|max:100',
            'apellido_paterno' => 'required|string|max:100',
            'apellido_materno' => 'required|string|max:100',
            'email' => ['required', 'email', 'max:150', Rule::unique('clientes')->ignore($cliente->id)],
            'telefono' => 'required|string|max:30',
            'direccion' => 'required|string|max:200',
            'comuna' => 'required|string|max:100',
            'direccion_servicio' => 'required|string|max:200',
            'comuna_servicio' => 'required|string|max:100',
            'tipo_servicio' => 'required|in:Residencial,Comercial,Industrial',
            'numero_factibilidad' => 'nullable|string|max:100',
            'proyecto_aprobado' => 'nullable|string|max:150',
            'numero_aprobacion' => 'nullable|string|max:100',
            'fecha_aprobacion' => 'nullable|date',
            'numero_serie' => 'required|string|max:100',
            'marca' => 'required|string|max:100',
            'modelo' => 'required|string|max:100',
            'tipo_medidor' => 'required|string|max:100',
            'fecha_instalacion' => 'required|date',
            'lectura_inicial' => 'required|numeric|min:0',
        ]);

        $cliente->update(collect($validated)->only([
            'nombre', 'apellido_paterno', 'apellido_materno', 'email', 'telefono', 'direccion', 'comuna',
        ])->all());

        $cuenta = $cliente->cuentas()->with('medidor')->first();
        if (!$cuenta) {
            return response()->json(['message' => 'El cliente no tiene una cuenta asociada.'], 422);
        }

        $cuenta->update(collect($validated)->only([
            'direccion_servicio', 'comuna_servicio', 'tipo_servicio', 'numero_factibilidad',
            'proyecto_aprobado', 'numero_aprobacion', 'fecha_aprobacion',
        ])->mapWithKeys(fn ($value, $key) => [$key === 'comuna_servicio' ? 'comuna' : $key])->all());

        if (!$cuenta->medidor) {
            return response()->json(['message' => 'La cuenta no tiene un medidor asociado.'], 422);
        }

        $cuenta->medidor->update([
            'numero_serie' => $validated['numero_serie'],
            'marca' => $validated['marca'],
            'modelo' => $validated['modelo'],
            'tipo' => $validated['tipo_medidor'],
            'fecha_instalacion' => $validated['fecha_instalacion'],
            'lectura_inicial' => $validated['lectura_inicial'],
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Información detallada actualizada correctamente.',
            'data' => $cliente->fresh()->load('cuentas.medidor'),
        ]);
    }

    /**
     * Remove the specified resource from storage.
     */
    public function destroy(Cliente $cliente)
    {
        //
    }
}
