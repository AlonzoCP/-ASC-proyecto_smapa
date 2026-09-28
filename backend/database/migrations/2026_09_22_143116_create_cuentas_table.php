<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('cuentas', function (Blueprint $table) {
            $table->id();
            $table->foreignId('cliente_id')->constrained('clientes')->onDelete('cascade');
            $table->string('numero_cuenta')->unique();
            $table->string('direccion_servicio');
            $table->string('comuna');
            $table->string('tipo_servicio');
            $table->decimal('saldo_actual', 10, 2)->default(0.00);
            $table->decimal('saldo_vencido', 10, 2)->default(0.00);
            $table->string('estado')->default('Activa');
            $table->date('fecha_alta');
            $table->date('fecha_baja')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('cuentas');
    }
};