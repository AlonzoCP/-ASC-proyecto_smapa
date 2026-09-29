<?php

namespace Database\Seeders;

use App\Models\User;
use App\Models\Cliente;
use App\Models\Cuenta;
use App\Models\Medidor;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        // Usuario Administrador
        User::create([
            'nombre' => 'Admin',
            'apellido' => 'Sistema',
            'email' => 'admin@smapa.cl',
            'password' => Hash::make('admin123'),
            'rol' => 'Administrador',
            'departamento' => 'DTI',
            'estado' => true,
        ]);

        // Usuario Trabajador
        User::create([
            'nombre' => 'Juan',
            'apellido' => 'Pérez',
            'email' => 'operador@smapa.cl',
            'password' => Hash::make('operador123'),
            'rol' => 'Trabajador',
            'departamento' => 'Lecturas y Operaciones',
            'estado' => true,
        ]);

        // Usuario Cliente
        User::create([
            'nombre' => 'María',
            'apellido' => 'González',
            'email' => 'cliente@smapa.cl',
            'password' => Hash::make('cliente123'),
            'rol' => 'Cliente',
            'departamento' => null,
            'estado' => true,
        ]);

        // 2. Crear Cliente de prueba
        $cliente = Cliente::create([
            'rut' => '12345678-9',
            'nombre' => 'Juan',
            'apellido_paterno' => 'Pérez',
            'apellido_materno' => 'Gómez',
            'email' => 'juan.perez@email.com',
            'telefono' => '+56912345678',
            'direccion' => 'Av. Pajaritos 1234',
            'comuna' => 'Maipú',
            'estado' => true,
            'fecha_registro' => now(),
        ]);

        // 3. Crear Cuenta de agua asociada al cliente
        Cuenta::create([
            'cliente_id' => $cliente->id,
            'numero_cuenta' => 'CTA-001234',
            'direccion_servicio' => 'Av. Pajaritos 1234',
            'comuna' => 'Maipú',
            'tipo_servicio' => 'Residencial',
            'saldo_actual' => 0.00,
            'saldo_vencido' => 0.00,
            'estado' => 'Activa',
            'fecha_alta' => now(),
        ]);

        // Crear Medidor de prueba asignado a la Cuenta 1
        Medidor::create([
            'cuenta_id' => 1,
            'numero_serie' => 'MED-998877',
            'marca' => 'Elster',
            'modelo' => 'V100',
            'tipo' => 'Domiciliario',
            'estado' => 'Operativo',
            'fecha_instalacion' => '2025-01-15',
            'lectura_inicial' => 100.00,
            'lectura_actual' => 150.00, // Histórico actual
        ]);
    }
}