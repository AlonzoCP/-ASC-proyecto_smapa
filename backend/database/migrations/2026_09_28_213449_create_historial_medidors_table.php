<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('historial_medidores', function (Blueprint $table) {
            $table->id();
            $table->foreignId('medidor_id')->constrained('medidores')->onDelete('cascade');
            $table->foreignId('cuenta_id')->nullable()->constrained('cuentas')->onDelete('set null');
            $table->foreignId('usuario_id')->nullable()->constrained('users')->onDelete('set null'); // Técnico que realiza la acción
            
            $table->enum('tipo_movimiento', ['ALTA', 'BAJA', 'REEMPLAZO', 'CALIBRACIÓN'])->default('ALTA'); // RU 30
            $table->dateTime('fecha')->useCurrent();
            $table->decimal('lectura_inicio', 10, 2)->nullable();
            $table->decimal('lectura_termino', 10, 2)->nullable();
            $table->text('observacion')->nullable();
            
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('historial_medidores');
    }
};