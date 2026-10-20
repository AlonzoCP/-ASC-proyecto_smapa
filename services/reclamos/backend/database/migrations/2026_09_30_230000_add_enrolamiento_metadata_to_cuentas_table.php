<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('cuentas', function (Blueprint $table) {
            $table->string('numero_factibilidad')->nullable()->after('tipo_servicio');
            $table->string('proyecto_aprobado')->nullable()->after('numero_factibilidad');
            $table->string('numero_aprobacion')->nullable()->after('proyecto_aprobado');
            $table->date('fecha_aprobacion')->nullable()->after('numero_aprobacion');
            $table->text('observacion_enrolamiento')->nullable()->after('fecha_aprobacion');
        });
    }

    public function down(): void
    {
        Schema::table('cuentas', function (Blueprint $table) {
            $table->dropColumn([
                'numero_factibilidad',
                'proyecto_aprobado',
                'numero_aprobacion',
                'fecha_aprobacion',
                'observacion_enrolamiento',
            ]);
        });
    }
};
