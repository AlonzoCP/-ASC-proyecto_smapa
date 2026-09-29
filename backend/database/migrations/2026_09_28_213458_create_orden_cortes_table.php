<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('orden_cortes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('cuenta_id')->constrained('cuentas')->onDelete('cascade');
            
            $table->string('numero_orden')->unique();
            $table->enum('tipo', ['CORTE', 'REPOSICIÓN']); // Exigido en documento
            $table->text('motivo');
            $table->enum('estado', ['Generada', 'En Terreno', 'Ejecutada', 'Cancelada'])->default('Generada');
            
            $table->dateTime('fecha_generacion')->useCurrent();
            $table->date('fecha_programada');
            $table->date('fecha_ejecucion')->nullable();
            $table->text('observacion')->nullable();
            
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('orden_cortes');
    }
};