<?php

use Illuminate\Support\Facades\Route;
use Illuminate\Support\Facades\DB;
use App\Http\Controllers\CuentaController;
use App\Http\Controllers\MedidorController;
use App\Http\Controllers\LecturaController;
use App\Http\Controllers\FacturaController;
use App\Http\Controllers\PagoController;
use App\Http\Controllers\ConvenioPagoController;
use App\Http\Controllers\SuscripcionPagoController;
use App\Http\Controllers\OrdenCorteController;
use App\Http\Controllers\ReporteController;

// -------------------------------------------------------------
// Sondas de Diagnóstico y Salud
// -------------------------------------------------------------
Route::get('/ping', function () {
    return response()->json(['status' => 'ok', 'service' => 'lecturas']);
});

Route::get('/health', function () {
    try {
        DB::connection()->getPdo();
        return response()->json(['status' => 'ok', 'node' => gethostname(), 'db' => 'up']);
    } catch (\Throwable $e) {
        return response()->json(['status' => 'error', 'node' => gethostname(), 'db' => 'down'], 503);
    }
});

// -------------------------------------------------------------
// Rutas Protegidas por JWT (Validación Middleware auth:api)
// -------------------------------------------------------------
Route::middleware(['auth:sanctum'])->group(function () {

    // Sucursal Virtual: Consultas Comerciales y Pagos de Clientes
    Route::prefix('cliente')->middleware(['portal:cliente', 'role:Cliente'])->group(function () {
        Route::get('cuentas', [CuentaController::class, 'index']);
        Route::get('cuentas/{id}', [CuentaController::class, 'show']);
        Route::get('cuentas/{id}/consumos', [ReporteController::class, 'historialConsumos']);
        Route::get('facturas', [FacturaController::class, 'index']);
        Route::get('facturas/{id}', [FacturaController::class, 'show']);
        Route::get('facturas/{id}/pdf', [FacturaController::class, 'downloadPdf']);
        Route::get('pagos', [PagoController::class, 'index']);
        Route::post('pagos', [PagoController::class, 'registrarPago']);
        Route::post('convenios', [ConvenioPagoController::class, 'crearConvenio']);
        Route::get('cortes', [OrdenCorteController::class, 'index']);
    });

    // Operación Comercial, Medidores y Lecturas (Panel Interno)
    Route::middleware(['portal:interno', 'role:Trabajador,Administrador'])->group(function () {
        Route::get('medidores/buscar', [MedidorController::class, 'buscar']);
        Route::apiResource('cuentas', CuentaController::class);
        Route::apiResource('medidores', MedidorController::class);
        Route::apiResource('lecturas', LecturaController::class);

        // RU 21 y RU 22: Facturación, DTE y Notas de Crédito
        Route::post('facturas/generar', [FacturaController::class, 'generarFactura']);
        Route::patch('facturas/{id}/anular', [FacturaController::class, 'anularConNotaCredito']);

        // RU 09 y RU 10: Altas y Bajas de Servicio
        Route::post('cuentas/alta', [CuentaController::class, 'altaServicio']);
        Route::post('cuentas/{id}/baja', [CuentaController::class, 'bajaServicio']);

        // Dashboard e Indicadores
        Route::get('reportes/dashboard', [ReporteController::class, 'dashboardKpis']);

        // RU 27: Cortes por Morosidad y Reposición
        Route::post('cortes/generar', [OrdenCorteController::class, 'generarOrdenCorte']);

        // RU 30: Parque de Medidores e Historiales
        Route::post('medidores/{id}/reemplazar', [MedidorController::class, 'reemplazar']);
        Route::patch('medidores/{id}/calibrar', [MedidorController::class, 'calibrar']);
        Route::get('medidores/{id}/historial', [MedidorController::class, 'historial']);
    });

    // Rutas Comunes para Todos los Perfiles
    Route::middleware(['role:Cliente,Trabajador,Administrador'])->group(function () {
        Route::apiResource('suscripciones-pago', SuscripcionPagoController::class);
        Route::apiResource('facturas', FacturaController::class)->only(['index', 'show']);
        Route::get('cuentas/{id}/consumos', [ReporteController::class, 'historialConsumos']);
        Route::get('pagos', [PagoController::class, 'index']);
        Route::post('pagos/registrar', [PagoController::class, 'registrarPago']);
        Route::post('convenios/crear', [ConvenioPagoController::class, 'crearConvenio']);
        Route::get('cortes', [OrdenCorteController::class, 'index']);
    });
});