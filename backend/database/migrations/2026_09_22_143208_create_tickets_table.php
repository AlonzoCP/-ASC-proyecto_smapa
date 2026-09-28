<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('tickets', function (Blueprint $table) {
            $table->id();
            $table->foreignId('cliente_id')->nullable()->constrained('clientes')->onDelete('cascade');
            $table->foreignId('cuenta_id')->nullable()->constrained('cuentas')->onDelete('cascade');
            $table->foreignId('usuario_id')->nullable()->constrained('users')->onDelete('set null'); // Usuario que registra o atiende
            
            $table->string('numero_ticket')->unique(); // Ej: TCK-2026-0001
            $table->enum('tipo', ['Solicitud', 'Reclamo', 'Consulta', 'Incidencia']); // Tipo de requerimiento
            $table->string('categoria')->nullable(); // Facturación, Fuga, Nuevo Servicio, etc.
            $table->enum('canal', ['Teléfono', 'Correo Electrónico', 'Chat en Línea', 'Sucursal Virtual', 'Presencial'])->default('Sucursal Virtual'); // RU 03
            
            $table->string('titulo');
            $table->text('descripcion');
            $table->enum('prioridad', ['Baja', 'Media', 'Alta', 'Urgente'])->default('Media');
            $table->enum('estado', ['Pendiente', 'En Proceso', 'Resuelto', 'Cerrado'])->default('Pendiente');
            $table->string('departamento_asignado')->nullable();
            
            $table->timestamp('fecha_creacion')->useCurrent();
            $table->timestamp('fecha_asignacion')->nullable();
            $table->timestamp('fecha_resolucion')->nullable();
            $table->timestamp('fecha_cierre')->nullable();
            
            $table->text('respuesta')->nullable();
            $table->integer('satisfaccion')->nullable(); // Puntuación 1-5
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('tickets');
    }
};