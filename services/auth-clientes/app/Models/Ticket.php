<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Ticket extends Model
{
    use HasFactory;

    protected $table = 'tickets';

    protected $fillable = [
        'cliente_id',
        'cuenta_id',
        'usuario_id',
        'numero_ticket',
        'tipo',
        'categoria',
        'canal',
        'titulo',
        'descripcion',
        'prioridad',
        'estado',
        'departamento_asignado',
        'fecha_creacion',
        'fecha_asignacion',
        'fecha_resolucion',
        'fecha_cierre',
        'respuesta',
        'satisfaccion',
    ];

    protected $casts = [
        'fecha_creacion' => 'datetime',
        'fecha_asignacion' => 'datetime',
        'fecha_resolucion' => 'datetime',
        'fecha_cierre' => 'datetime',
        'satisfaccion' => 'integer',
    ];

    // Relaciones
    public function cliente()
    {
        return $this->belongsTo(Cliente::class, 'cliente_id');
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