<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Factura extends Model
{
    use HasFactory;

    protected $table = 'facturas';

    protected $fillable = [
        'cuenta_id',
        'numero',
        'tipo_documento',
        'folio',
        'periodo',
        'fecha_emision',
        'fecha_vencimiento',
        'lectura_anterior',
        'lectura_actual',
        'consumo',
        'subtotal',
        'subsidio',
        'iva',
        'total',
        'saldo_pendiente',
        'estado',
        'motivo_anulacion',
    ];

    protected $casts = [
        'fecha_emision' => 'date',
        'fecha_vencimiento' => 'date',
        'lectura_anterior' => 'decimal:2',
        'lectura_actual' => 'decimal:2',
        'consumo' => 'decimal:2',
        'subtotal' => 'decimal:2',
        'subsidio' => 'decimal:2',
        'iva' => 'decimal:2',
        'total' => 'decimal:2',
        'saldo_pendiente' => 'decimal:2',
    ];

    // Relaciones
    public function cuenta()
    {
        return $this->belongsTo(Cuenta::class, 'cuenta_id');
    }

    public function pagos()
    {
        return $this->hasMany(Pago::class, 'factura_id');
    }

    public function dte()
    {
        return $this->hasOne(Dte::class, 'factura_id');
    }

    public function tarifas()
    {
        return $this->belongsToMany(Tarifa::class, 'factura_tarifa');
    }
}