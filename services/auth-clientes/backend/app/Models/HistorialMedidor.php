<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class HistorialMedidor extends Model
{
    use HasFactory;

    protected $table = 'historial_medidores';

    protected $fillable = [
        'medidor_id',
        'cuenta_id',
        'usuario_id',
        'tipo_movimiento',
        'fecha',
        'lectura_inicio',
        'lectura_termino',
        'observacion',
    ];

    protected $casts = [
        'fecha' => 'datetime',
        'lectura_inicio' => 'decimal:2',
        'lectura_termino' => 'decimal:2',
    ];

    public function medidor()
    {
        return $this->belongsTo(Medidor::class, 'medidor_id');
    }

    public function cuenta()
    {
        return $this->belongsTo(Cuenta::class, 'cuenta_id');
    }

    public function usuario()
    {
        return $this->belongsTo(User::class, 'usuario_id');
    }
}