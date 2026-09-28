<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('facturas', function (Blueprint $table) {
            $table->id();
            $table->foreignId('cuenta_id')->constrained('cuentas')->onDelete('cascade');
            $table->string('numero')->unique();
            $table->string('tipo_documento');
            $table->string('folio')->nullable();
            $table->string('periodo');
            $table->date('fecha_emision');
            $table->date('fecha_vencimiento');
            $table->decimal('lectura_anterior', 10, 2);
            $table->decimal('lectura_actual', 10, 2);
            $table->decimal('consumo', 10, 2);
            $table->decimal('subtotal', 10, 2);
            $table->decimal('subsidio', 10, 2)->default(0.00);
            $table->decimal('iva', 10, 2);
            $table->decimal('total', 10, 2);
            $table->decimal('saldo_pendiente', 10, 2);
            $table->string('estado')->default('Emitida');
            $table->text('motivo_anulacion')->nullable();
            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('facturas');
    }
};
