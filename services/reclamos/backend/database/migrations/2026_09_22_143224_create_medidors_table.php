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
        Schema::create('medidores', function (Blueprint $table) {
            $table->id();
            $table->foreignId('cuenta_id')->nullable()->constrained('cuentas')->onDelete('set null');
            $table->string('numero_serie')->unique();
            $table->string('marca');
            $table->string('modelo');
            $table->string('tipo');
            $table->string('estado')->default('Operativo');
            $table->date('fecha_instalacion');
            $table->date('fecha_baja')->nullable();
            $table->date('fecha_ultima_calibracion')->nullable();
            $table->decimal('lectura_inicial', 10, 2)->default(0.00);
            $table->decimal('lectura_actual', 10, 2)->default(0.00);
            $table->timestamps();
        });
    }
    
    public function down(): void
    {
        Schema::dropIfExists('medidors');
    }
};
