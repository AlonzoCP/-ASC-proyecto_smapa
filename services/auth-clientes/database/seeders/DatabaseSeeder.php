<?php

namespace Database\Seeders;

use App\Models\User;
use App\Models\Cliente;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        User::firstOrCreate(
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

        User::firstOrCreate(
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

        User::firstOrCreate(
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

        Cliente::updateOrCreate(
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
    }
}
