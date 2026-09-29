<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('lecturas', function (Blueprint $table) {
            $table->id();
            $table->foreignId('medidor_id')->constrained('medidores')->onDelete('cascade');
            $table->foreignId('usuario_id')->nullable()->constrained('users')->onDelete('set null'); // Operador en terreno
            
            $table->dateTime('fecha_lectura');
            $table->decimal('valor', 10, 2); // Lectura en m3 registrada
            $table->decimal('consumo', 10, 2); // Diferencia con la lectura anterior
            $table->enum('tipo_lectura', ['Manual', 'Telemedición', 'Estimada'])->default('Manual'); // RU 18 / RU 19
            $table->enum('origen', ['Dispositivo Móvil', 'Sistema Central', 'Sensor AMR/AMI'])->default('Dispositivo Móvil');
            
            $table->string('imagen')->nullable(); // Ruta o URL de evidencia fotográfica (RU 18)
            $table->text('incidencia')->nullable(); // Sin acceso, medidor trabado, fuga (RU 18)
            $table->text('observacion')->nullable();
            
            $table->string('estado_validacion')->default('Valida'); // Valida, Pendiente, Rechazada
            $table->boolean('es_atipica')->default(false); // Algoritmo RU 20
            
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('lecturas');
    }
};