<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Cuenta extends Model
{
    use HasFactory;

    protected $table = 'cuentas';

    protected $fillable = [
        'cliente_id',
        'numero_cuenta',
        'direccion_servicio',
        'comuna',
        'tipo_servicio',
        'numero_factibilidad',
        'proyecto_aprobado',
        'numero_aprobacion',
        'fecha_aprobacion',
        'observacion_enrolamiento',
        'saldo_actual',
        'saldo_vencido',
        'estado',
        'fecha_alta',
        'fecha_baja',
    ];

    protected $casts = [
        'saldo_actual' => 'decimal:2',
        'saldo_vencido' => 'decimal:2',
        'fecha_alta' => 'date',
        'fecha_baja' => 'date',
        'fecha_aprobacion' => 'date',
    ];

    // Relaciones
    public function cliente()
    {
        return $this->belongsTo(Cliente::class, 'cliente_id');
    }

    public function medidor()
    {
        return $this->hasOne(Medidor::class, 'cuenta_id');
    }

    public function facturas()
    {
        return $this->hasMany(Factura::class, 'cuenta_id');
    }

    public function pagos()
    {
        return $this->hasMany(Pago::class, 'cuenta_id');
    }

    public function tickets()
    {
        return $this->hasMany(Ticket::class, 'cuenta_id');
    }

    public function conveniosPago()
    {
        return $this->hasMany(ConvenioPago::class, 'cuenta_id');
    }

    public function ordenesCorte()
    {
        return $this->hasMany(OrdenCorte::class, 'cuenta_id');
    }

    public function suscripcionesPago()
    {
        return $this->hasMany(SuscripcionPago::class, 'cuenta_id');
    }
}