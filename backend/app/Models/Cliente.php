<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Cliente extends Model
{
    use HasFactory;

    protected $table = 'clientes';

    protected $fillable = [
        'rut',
        'nombre',
        'apellido_paterno',
        'apellido_materno',
        'email',
        'telefono',
        'direccion',
        'comuna',
        'estado',
        'fecha_registro',
    ];

    protected $casts = [
        'estado' => 'boolean',
        'fecha_registro' => 'datetime',
    ];

    // Relaciones
    public function cuentas()
    {
        return $this->hasMany(Cuenta::class, 'cliente_id');
    }
    
    public function tickets()
    {
        return $this->hasMany(Ticket::class, 'cliente_id');
    }

    public function notificaciones()
    {
        return $this->hasMany(Notificacion::class, 'cliente_id');
    }

    public function suscripcionesPago()
    {
        return $this->hasMany(SuscripcionPago::class, 'cliente_id');
    }
}
