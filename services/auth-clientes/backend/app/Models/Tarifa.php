<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Tarifa extends Model
{
    use HasFactory;

    protected $table = 'tarifas';

    protected $fillable = [
        'nombre',
        'tipo_servicio',
        'tramo_desde',
        'tramo_hasta',
        'valor_unitario',
        'cargo_fijo',
        'fecha_inicio',
        'fecha_fin',
        'estado',
    ];

    protected $casts = [
        'tramo_desde' => 'decimal:2',
        'tramo_hasta' => 'decimal:2',
        'valor_unitario' => 'decimal:2',
        'cargo_fijo' => 'decimal:2',
        'fecha_inicio' => 'date',
        'fecha_fin' => 'date',
        'estado' => 'boolean',
    ];

    public function facturas()
    {
        return $this->belongsToMany(Factura::class, 'factura_tarifa');
    }
}