<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('dtes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('factura_id')->constrained('facturas')->onDelete('cascade');
            $table->string('tipo_dte');
            $table->string('folio');
            $table->date('fecha_emision');
            $table->string('estado_sii')->default('Generado');
            $table->string('track_id')->nullable();
            $table->text('xml')->nullable();
            $table->timestamp('fecha_envio_sii')->nullable();
            $table->timestamp('fecha_respuesta_sii')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('dtes');
    }
};