<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Dte extends Model
{
    use HasFactory;

    protected $table = 'dtes';

    protected $fillable = [
        'factura_id',
        'tipo_dte',
        'folio',
        'fecha_emision',
        'estado_sii',
        'track_id',
        'xml',
        'fecha_envio_sii',
        'fecha_respuesta_sii',
    ];

    protected $casts = [
        'fecha_emision' => 'date',
        'fecha_envio_sii' => 'datetime',
        'fecha_respuesta_sii' => 'datetime',
    ];

    public function factura()
    {
        return $this->belongsTo(Factura::class, 'factura_id');
    }
}