<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Lectura extends Model
{
    use HasFactory;

    protected $table = 'lecturas';

    protected $fillable = [
        'medidor_id',
        'usuario_id',
        'fecha_lectura',
        'valor',
        'consumo',
        'tipo_lectura',
        'origen',
        'imagen',
        'incidencia',
        'observacion',
        'estado_validacion',
        'es_atipica',
        'ia_puntaje',
        'ia_consumo_esperado',
        'ia_motivo',
        'ia_modelo',
    ];

    protected $casts = [
        'fecha_lectura' => 'datetime',
        'valor' => 'decimal:2',
        'consumo' => 'decimal:2',
        'es_atipica' => 'boolean',
        'ia_puntaje' => 'float',
        'ia_consumo_esperado' => 'decimal:2',
    ];

    // Relaciones
    public function medidor()
    {
        return $this->belongsTo(Medidor::class, 'medidor_id');
    }

    public function usuario()
    {
        return $this->belongsTo(User::class, 'usuario_id');
    }
}