<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('pagos', function (Blueprint $table) {
            $table->id();
            $table->foreignId('cuenta_id')->constrained('cuentas')->onDelete('cascade');
            $table->foreignId('factura_id')->nullable()->constrained('facturas')->onDelete('set null');
            
            $table->decimal('monto', 10, 2);
            $table->dateTime('fecha_pago');
            $table->string('medio_pago'); // Webpay, Transferencia, Caja, Servipag
            $table->string('numero_transaccion')->unique();
            $table->enum('estado', ['Procesado', 'Conciliado', 'Rechazado'])->default('Procesado');
            $table->string('referencia')->nullable();
            $table->dateTime('fecha_conciliacion')->nullable();
            $table->text('observacion')->nullable();
            
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pagos');
    }
};