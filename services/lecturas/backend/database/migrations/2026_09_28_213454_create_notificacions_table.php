<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('notificaciones', function (Blueprint $table) {
            $table->id();
            $table->foreignId('cliente_id')->constrained('clientes')->onDelete('cascade');
            $table->enum('tipo', ['Cobranza', 'Mantenimiento', 'Informativo']);
            $table->enum('canal', ['Correo Electrónico', 'SMS', 'Sucursal Virtual']);
            $table->string('titulo');
            $table->text('mensaje');
            $table->string('estado')->default('Enviado');
            $table->dateTime('fecha_envio')->useCurrent();
            $table->dateTime('fecha_lectura')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('notificaciones');
    }
};