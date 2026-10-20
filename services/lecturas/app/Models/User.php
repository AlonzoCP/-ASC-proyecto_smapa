<?php

namespace App\Models;

// use Illuminate\Contracts\Auth\MustVerifyEmail;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;
use Tymon\JWTAuth\Contracts\JWTSubject;

class User extends Authenticatable implements JWTSubject
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    /**
     * Nombre de la tabla asociada (opcional si usas 'users', o 'usuarios' si decidiste cambiarlo en tu migración)
     */
    protected $table = 'users';

    /**
     * Los atributos asignables en masa (Mass Assignment).
     *
     * @var list<string>
     */
    protected $fillable = [ 'id', 'email', 'rol' ];

    /**
     * Los atributos ocultos para la serialización.
     *
     * @var list<string>
     */
    protected $hidden = [
        'password',
        'remember_token',
    ];
    
    public function getJWTIdentifier()
    {
        return $this->getKey();
    }

    public function getJWTCustomClaims()
    {
        return [];
    }

    /**
     * Conversión de tipos de atributos (Casts).
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'estado' => 'boolean',
            'ultimo_acceso' => 'datetime',
        ];
    }

    // ==========================================
    // Relaciones especificadas en el documento
    // ==========================================

    /**
     * Un Usuario puede tener cero o muchos Tickets asignados/creados.
     */
    public function tickets()
    {
        return $this->hasMany(Ticket::class, 'usuario_id');
    }

    /**
     * Un Usuario (trabajador en terreno) puede registrar cero o muchas Lecturas.
     */
    public function lecturas()
    {
        return $this->hasMany(Lectura::class, 'usuario_id');
    }

    /**
     * Un Usuario puede registrar cero o muchos registros en HistorialMedidor.
     */
    public function historialesMedidor()
    {
        return $this->hasMany(HistorialMedidor::class, 'usuario_id');
    }
}