<?php

namespace Database\Seeders;

use App\Models\User;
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
    }
}