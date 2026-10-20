<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class Cliente extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    protected $table = 'clientes';

    protected $fillable = [
        'rut',
        'nombre',
        'apellido_paterno',
        'apellido_materno',
        'email',
        'password',
        'telefono',
        'direccion',
        'comuna',
        'estado',
        'fecha_registro',
    ];

    protected $hidden = [
        'password',
        'remember_token',
    ];

    protected $casts = [
        'password' => 'hashed',
        'estado' => 'boolean',
        'fecha_registro' => 'datetime',
    ];

    /**
     * Accesor para rol de cliente en RBAC
     */
    public function getRolAttribute(): string
    {
        return 'Cliente';
    }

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
