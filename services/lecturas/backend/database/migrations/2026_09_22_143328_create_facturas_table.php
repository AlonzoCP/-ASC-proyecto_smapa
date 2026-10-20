<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('facturas', function (Blueprint $table) {
            $table->id();
            $table->foreignId('cuenta_id')->constrained('cuentas')->onDelete('cascade');
            
            $table->string('numero')->unique(); // Ej: F33-0000001
            $table->enum('tipo_documento', ['Boleta Electrónica', 'Factura Electrónica', 'Nota de Crédito', 'Nota de Débito'])->default('Boleta Electrónica');
            $table->string('folio')->nullable();
            $table->string('periodo'); // Ej: 2026-09
            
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
            
            $table->enum('estado', ['Emitida', 'Pagada', 'Anulada', 'Ajustada'])->default('Emitida');
            $table->text('motivo_anulacion')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('facturas');
    }
};