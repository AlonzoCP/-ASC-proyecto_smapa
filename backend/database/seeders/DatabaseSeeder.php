<?php

namespace Database\Seeders;

use App\Models\User;
use App\Models\Cliente;
use App\Models\Cuenta;
use App\Models\Medidor;
use App\Models\Tarifa;
use App\Models\Lectura;
use App\Models\Factura;
use App\Models\Dte;
use App\Models\Ticket;
use App\Models\ConvenioPago;
use App\Models\CuotaConvenio;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        // 1. Usuarios del sistema según perfiles SMAPA (RU 01)
        $admin = User::firstOrCreate(
            ['email' => 'admin@smapa.cl'],
            [
                'nombre' => 'Admin',
                'apellido' => 'Sistema',
                'password' => Hash::make('admin123'),
                'rol' => 'Administrador',
                'departamento' => 'DTI Comercial',
                'estado' => true,
            ]
        );

        $operador = User::firstOrCreate(
            ['email' => 'operador@smapa.cl'],
            [
                'nombre' => 'Juan',
                'apellido' => 'Pérez',
                'password' => Hash::make('operador123'),
                'rol' => 'Trabajador',
                'departamento' => 'Lecturas y Terreno',
                'estado' => true,
            ]
        );

        $clienteUser = User::firstOrCreate(
            ['email' => 'cliente@smapa.cl'],
            [
                'nombre' => 'María',
                'apellido' => 'González',
                'password' => Hash::make('cliente123'),
                'rol' => 'Cliente',
                'departamento' => 'Sucursal Virtual',
                'estado' => true,
            ]
        );

        // 2. Cliente de prueba para Sucursal Virtual (Autenticación por RUT o Correo)
        $cliente = Cliente::updateOrCreate(
            ['rut' => '12345678-9'],
            [
                'nombre' => 'Juan',
                'apellido_paterno' => 'Pérez',
                'apellido_materno' => 'Gómez',
                'email' => 'cliente@smapa.cl',
                'password' => Hash::make('cliente123'),
                'telefono' => '+56912345678',
                'direccion' => 'Av. Pajaritos 1234',
                'comuna' => 'Maipú',
                'estado' => true,
                'fecha_registro' => now(),
            ]
        );

        // 3. Cuenta de agua asociada al cliente
        $cuenta = Cuenta::firstOrCreate(
            ['numero_cuenta' => 'CTA-001234'],
            [
                'cliente_id' => $cliente->id,
                'direccion_servicio' => 'Av. Pajaritos 1234',
                'comuna' => 'Maipú',
                'tipo_servicio' => 'Residencial',
                'saldo_actual' => 38450.00,
                'saldo_vencido' => 0.00,
                'estado' => 'Activa',
                'fecha_alta' => now()->subMonths(6)->toDateString(),
            ]
        );

        // 4. Medidor de prueba asignado a la Cuenta 1 (RU 30)
        $medidor = Medidor::firstOrCreate(
            ['numero_serie' => 'MED-998877'],
            [
                'cuenta_id' => $cuenta->id,
                'marca' => 'Elster',
                'modelo' => 'V100',
                'tipo' => 'Domiciliario',
                'estado' => 'Operativo',
                'fecha_instalacion' => '2025-01-15',
                'lectura_inicial' => 100.00,
                'lectura_actual' => 210.00,
            ]
        );

        // 5. Tarifa base para cálculo de consumo (RU 21)
        Tarifa::firstOrCreate(
            ['tipo_servicio' => 'Residencial'],
            [
                'nombre' => 'Tarifa Residencial Agua Potable y Alcantarillado',
                'tramo_desde' => 0.00,
                'tramo_hasta' => 50.00,
                'valor_unitario' => 650.00,
                'cargo_fijo' => 1200.00,
                'fecha_inicio' => '2026-01-01',
                'estado' => true,
            ]
        );

        // 6. Lecturas históricas de los últimos meses (RU 18, RU 20)
        if (Lectura::count() === 0) {
            $lecturasHist = [
                ['fecha' => now()->subMonths(5), 'valor' => 120.00, 'consumo' => 20.00, 'es_atipica' => false],
                ['fecha' => now()->subMonths(4), 'valor' => 141.00, 'consumo' => 21.00, 'es_atipica' => false],
                ['fecha' => now()->subMonths(3), 'valor' => 160.00, 'consumo' => 19.00, 'es_atipica' => false],
                ['fecha' => now()->subMonths(2), 'valor' => 180.00, 'consumo' => 20.00, 'es_atipica' => false],
                ['fecha' => now()->subMonths(1), 'valor' => 210.00, 'consumo' => 30.00, 'es_atipica' => false],
            ];

            foreach ($lecturasHist as $lh) {
                Lectura::create([
                    'medidor_id' => $medidor->id,
                    'usuario_id' => $operador->id,
                    'fecha_lectura' => $lh['fecha'],
                    'valor' => $lh['valor'],
                    'consumo' => $lh['consumo'],
                    'tipo_lectura' => 'Manual',
                    'origen' => 'Dispositivo Móvil',
                    'estado_validacion' => 'Valida',
                    'es_atipica' => $lh['es_atipica'],
                ]);
            }
        }

        // 7. Factura / Boleta Electrónica y DTE con el SII (RU 21)
        if (Factura::count() === 0) {
            $factura = Factura::create([
                'cuenta_id' => $cuenta->id,
                'numero' => 'BOL-202609-000001',
                'tipo_documento' => 'Boleta Electrónica',
                'folio' => '384912',
                'periodo' => '2026-09',
                'fecha_emision' => now()->subDays(5)->toDateString(),
                'fecha_vencimiento' => now()->addDays(15)->toDateString(),
                'lectura_anterior' => 180.00,
                'lectura_actual' => 210.00,
                'consumo' => 30.00,
                'subtotal' => 20700.00,
                'subsidio' => 0.00,
                'iva' => 3933.00,
                'total' => 38450.00,
                'saldo_pendiente' => 38450.00,
                'estado' => 'Emitida',
            ]);

            Dte::create([
                'factura_id' => $factura->id,
                'tipo_dte' => '39',
                'folio' => $factura->folio,
                'fecha_emision' => $factura->fecha_emision,
                'estado_sii' => 'Aceptado',
                'track_id' => 'TRACK-SII-' . Str::random(10),
                'xml' => '<DTE version="1.0"><Documento ID="DTE-'.$factura->folio.'"></Documento></DTE>',
                'fecha_envio_sii' => now()->subDays(5),
                'fecha_respuesta_sii' => now()->subDays(5),
            ]);
        }

        // 8. Tickets iniciales de prueba (RU 03, RU 05, RU 14)
        if (Ticket::count() === 0) {
            Ticket::create([
                'cliente_id' => $cliente->id,
                'cuenta_id' => $cuenta->id,
                'usuario_id' => $admin->id,
                'numero_ticket' => 'TCK-2026-00001',
                'tipo' => 'Reclamo',
                'categoria' => 'Fuga en Red',
                'canal' => 'Sucursal Virtual',
                'titulo' => 'Fuga de agua en vereda frontal',
                'descripcion' => 'Se observa salida constante de agua potable en la calzada frente al domicilio.',
                'prioridad' => 'Alta',
                'estado' => 'En Proceso',
                'departamento_asignado' => 'Departamento de Operaciones y Redes',
                'fecha_creacion' => now()->subDays(2),
                'fecha_asignacion' => now()->subDays(1),
            ]);
        }
    }
}