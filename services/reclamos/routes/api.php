<?php

use Illuminate\Support\Facades\Route;
use Illuminate\Support\Facades\DB;
use App\Http\Controllers\TicketController;
use App\Http\Controllers\NotificacionController;

// -------------------------------------------------------------
// Sondas de Diagnóstico y Salud
// -------------------------------------------------------------
Route::get('/ping', function () {
    return response()->json(['status' => 'ok', 'service' => 'reclamos']);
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

    // Sucursal Virtual: Exclusivo para Clientes
    Route::prefix('cliente')->middleware(['portal:cliente', 'role:Cliente'])->group(function () {
        Route::get('tickets', [TicketController::class, 'index']);
        Route::post('tickets', [TicketController::class, 'store']);
        Route::get('tickets/estado/{numero_ticket}', [TicketController::class, 'consultarEstado']);
        Route::get('tickets/{id}', [TicketController::class, 'show']);
        Route::get('notificaciones', [NotificacionController::class, 'index']);
    });

    // Panel Interno: Gestión Operativa de Incidencias y Reclamos
    Route::prefix('interno')->middleware(['portal:interno', 'role:Trabajador,Administrador'])->group(function () {
        Route::get('tickets', [TicketController::class, 'index']);
        Route::get('tickets/{id}', [TicketController::class, 'show']);
        Route::patch('tickets/{id}', [TicketController::class, 'update']);
        Route::patch('tickets/{id}/asignar', [TicketController::class, 'asignar']);
        Route::patch('tickets/{id}/resolver', [TicketController::class, 'resolver']);
    });

    // RU 17 y RU 25: Notificaciones Masivas y Comunicaciones
    Route::middleware(['portal:interno', 'role:Trabajador,Administrador'])->group(function () {
        Route::post('notificaciones/enviar', [NotificacionController::class, 'enviar']);
    });

    // Accesos globales de soporte para todos los perfiles autenticados
    Route::middleware(['role:Cliente,Trabajador,Administrador'])->group(function () {
        Route::apiResource('tickets', TicketController::class);
        Route::get('tickets/estado/{numero_ticket}', [TicketController::class, 'consultarEstado']);
        Route::get('notificaciones', [NotificacionController::class, 'index']);
    });
});