<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CuotaConvenio extends Model
{
    use HasFactory;

    protected $table = 'cuota_convenios';

    protected $fillable = [
        'convenio_pago_id',
        'numero_cuota',
        'fecha_vencimiento',
        'monto',
        'monto_pagado',
        'saldo',
        'estado',
        'fecha_pago',
    ];

    protected $casts = [
        'numero_cuota' => 'integer',
        'fecha_vencimiento' => 'date',
        'fecha_pago' => 'date',
        'monto' => 'decimal:2',
        'monto_pagado' => 'decimal:2',
        'saldo' => 'decimal:2',
    ];

    public function convenioPago()
    {
        return $this->belongsTo(ConvenioPago::class, 'convenio_pago_id');
    }
}