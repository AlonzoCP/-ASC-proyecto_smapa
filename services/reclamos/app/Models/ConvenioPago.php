<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class ConvenioPago extends Model
{
    use HasFactory;

    protected $table = 'convenio_pagos';

    protected $fillable = [
        'cuenta_id',
        'numero_convenio',
        'fecha_inicio',
        'fecha_termino',
        'monto_total',
        'monto_inicial',
        'saldo_pendiente',
        'cantidad_cuotas',
        'estado',
    ];

    protected $casts = [
        'fecha_inicio' => 'date',
        'fecha_termino' => 'date',
        'monto_total' => 'decimal:2',
        'monto_inicial' => 'decimal:2',
        'saldo_pendiente' => 'decimal:2',
        'cantidad_cuotas' => 'integer',
    ];

    public function cuenta()
    {
        return $this->belongsTo(Cuenta::class, 'cuenta_id');
    }

    public function cuotas()
    {
        return $this->hasMany(CuotaConvenio::class, 'convenio_pago_id');
    }
}