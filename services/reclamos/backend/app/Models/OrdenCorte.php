<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class OrdenCorte extends Model
{
    use HasFactory;

    protected $table = 'orden_cortes';

    protected $fillable = [
        'cuenta_id',
        'numero_orden',
        'tipo',
        'motivo',
        'estado',
        'fecha_generacion',
        'fecha_programada',
        'fecha_ejecucion',
        'observacion',
    ];

    protected $casts = [
        'fecha_generacion' => 'datetime',
        'fecha_programada' => 'date',
        'fecha_ejecucion' => 'date',
    ];

    public function cuenta()
    {
        return $this->belongsTo(Cuenta::class, 'cuenta_id');
    }
}