<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * RU 20 con IA: resultado de la evaluación de ai-service en cada lectura.
 * Todas las columnas aceptan NULL: las lecturas anteriores no se modifican.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('lecturas', function (Blueprint $table) {
            $table->decimal('ia_puntaje', 5, 3)->nullable()->after('es_atipica');          // 0 a 1: más alto, más atípico
            $table->decimal('ia_consumo_esperado', 10, 2)->nullable()->after('ia_puntaje'); // m3 esperados ese mes
            $table->string('ia_motivo', 255)->nullable()->after('ia_consumo_esperado');      // explicación para el operador
            $table->string('ia_modelo', 40)->nullable()->after('ia_motivo');                 // modelo usado o "regla-promedio"
        });
    }

    public function down(): void
    {
        Schema::table('lecturas', function (Blueprint $table) {
            $table->dropColumn(['ia_puntaje', 'ia_consumo_esperado', 'ia_motivo', 'ia_modelo']);
        });
    }
};
