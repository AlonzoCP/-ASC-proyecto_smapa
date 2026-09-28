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
        Schema::create('lecturas', function (Blueprint $table) {
            $table->id();
            $table->foreignId('medidor_id')->constrained('medidores')->onDelete('cascade');
            $table->foreignId('usuario_id')->nullable()->constrained('users')->onDelete('set null');
            $table->dateTime('fecha_lectura');
            $table->decimal('valor', 10, 2);
            $table->decimal('consumo', 10, 2);
            $table->string('tipo_lectura');
            $table->string('origen');
            $table->string('imagen')->nullable();
            $table->text('incidencia')->nullable();
            $table->text('observacion')->nullable();
            $table->string('estado_validacion')->default('Pendiente');
            $table->boolean('es_atipica')->default(false);
            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('lecturas');
    }
};
