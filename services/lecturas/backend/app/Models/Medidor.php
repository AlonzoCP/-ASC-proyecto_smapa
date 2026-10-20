<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Medidor extends Model
{
    use HasFactory;

    protected $table = 'medidores';

    protected $fillable = [
        'cuenta_id',
        'numero_serie',
        'marca',
        'modelo',
        'tipo',
        'estado',
        'fecha_instalacion',
        'fecha_baja',
        'fecha_ultima_calibracion',
        'lectura_inicial',
        'lectura_actual',
    ];

    protected $casts = [
        'fecha_instalacion' => 'date',
        'fecha_baja' => 'date',
        'fecha_ultima_calibracion' => 'date',
        'lectura_inicial' => 'decimal:2',
        'lectura_actual' => 'decimal:2',
    ];

    // Relaciones
    public function cuenta()
    {
        return $this->belongsTo(Cuenta::class, 'cuenta_id');
    }

    public function lecturas()
    {
        return $this->hasMany(Lectura::class, 'medidor_id');
    }

    public function historiales()
    {
        return $this->hasMany(HistorialMedidor::class, 'medidor_id');
    }
}