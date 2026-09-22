<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\ClienteController;
use App\Http\Controllers\CuentaController;
use App\Http\Controllers\TicketController;
use App\Http\Controllers\MedidorController;
use App\Http\Controllers\LecturaController;
use App\Http\Controllers\FacturaController;
use App\Http\Controllers\SuscripcionPagoController;

// Ruta de prueba para verificar disponibilidad de la API
Route::get('/ping', function () {
    return response()->json([
        'status' => 'ok',
        'message' => 'Backend SMAPA Comercial operativo'
    ]);
});

// Rutas API tipo CRUD para cada recurso del módulo
Route::apiResource('clientes', ClienteController::class);
Route::apiResource('cuentas', CuentaController::class);
Route::apiResource('tickets', TicketController::class);
Route::apiResource('medidores', MedidorController::class);
Route::apiResource('lecturas', LecturaController::class);
Route::apiResource('facturas', FacturaController::class);
Route::apiResource('suscripciones-pago', SuscripcionPagoController::class);