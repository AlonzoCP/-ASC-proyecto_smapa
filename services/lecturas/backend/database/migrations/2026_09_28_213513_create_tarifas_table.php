<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('tarifas', function (Blueprint $table) {
            $table->id();
            $table->string('nombre');
            $table->string('tipo_servicio');
            $table->decimal('tramo_desde', 10, 2)->default(0.00);
            $table->decimal('tramo_hasta', 10, 2)->nullable();
            $table->decimal('valor_unitario', 10, 2);
            $table->decimal('cargo_fijo', 10, 2);
            $table->date('fecha_inicio');
            $table->date('fecha_fin')->nullable();
            $table->boolean('estado')->default(true);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('tarifas');
    }
};