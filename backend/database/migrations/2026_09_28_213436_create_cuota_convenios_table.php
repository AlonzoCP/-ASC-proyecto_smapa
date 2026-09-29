<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('cuota_convenios', function (Blueprint $table) {
            $table->id();
            $table->foreignId('convenio_pago_id')->constrained('convenio_pagos')->onDelete('cascade');
            
            $table->integer('numero_cuota');
            $table->date('fecha_vencimiento');
            $table->decimal('monto', 10, 2);
            $table->decimal('monto_pagado', 10, 2)->default(0.00);
            $table->decimal('saldo', 10, 2);
            $table->enum('estado', ['Pendiente', 'Pagada', 'Vencida'])->default('Pendiente');
            $table->date('fecha_pago')->nullable();
            
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('cuota_convenios');
    }
};