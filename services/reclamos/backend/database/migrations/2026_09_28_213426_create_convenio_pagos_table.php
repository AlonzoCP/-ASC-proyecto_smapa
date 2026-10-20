<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('convenio_pagos', function (Blueprint $table) {
            $table->id();
            $table->foreignId('cuenta_id')->constrained('cuentas')->onDelete('cascade');
            
            $table->string('numero_convenio')->unique();
            $table->date('fecha_inicio');
            $table->date('fecha_termino');
            $table->decimal('monto_total', 10, 2);
            $table->decimal('monto_inicial', 10, 2);
            $table->decimal('saldo_pendiente', 10, 2);
            $table->integer('cantidad_cuotas');
            $table->enum('estado', ['Vigente', 'Al Dia', 'Incumplido', 'Finalizado'])->default('Vigente');
            
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('convenio_pagos');
    }
};