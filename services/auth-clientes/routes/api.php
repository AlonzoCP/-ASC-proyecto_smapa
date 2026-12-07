<?php

use Illuminate\Support\Facades\Route;
use Illuminate\Support\Facades\DB;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\ClienteController;
use App\Http\Controllers\PersonalController;
use App\Http\Controllers\EnrolamientoController;

// -------------------------------------------------------------
// Sondas de Diagnóstico y Salud
// -------------------------------------------------------------
Route::get('/ping', function () {
    return response()->json(['status' => 'ok', 'service' => 'auth-clientes']);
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
// Autenticación Pública (Emisión de JWT)
// -------------------------------------------------------------
Route::prefix('auth')->group(function () {
    Route::post('/cliente/login', [AuthController::class, 'clienteLogin']);
    Route::post('/interno/login', [AuthController::class, 'internoLogin']);
    // Unidad 3: se elimino POST /api/auth/login (login generico sin uso que respondia 500)
});

// -------------------------------------------------------------
// Rutas Protegidas (Requieren Token Bearer JWT)
// -------------------------------------------------------------
Route::middleware(['auth:sanctum'])->group(function () {

    // Contrato de la Unidad 1: rutas que usa el frontend
    Route::get('/me', [AuthController::class, 'profile']);
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::put('/perfil', [AuthController::class, 'updateProfile']);

    Route::prefix('auth')->group(function () {
        Route::get('/me', [AuthController::class, 'profile']);
        Route::post('/logout', [AuthController::class, 'logout']);
        Route::put('/perfil', [AuthController::class, 'updateProfile']);

        Route::prefix('portal')->middleware(['portal:cliente', 'role:Cliente'])->group(function () {
            Route::get('/cliente/me', [AuthController::class, 'profile']);
        });

        Route::prefix('portal')->middleware(['portal:interno', 'role:Trabajador,Administrador'])->group(function () {
            Route::get('/interno/me', [AuthController::class, 'profile']);
        });
    });

    // Perfil en Sucursal Virtual
    Route::prefix('cliente')->middleware(['portal:cliente', 'role:Cliente'])->group(function () {
        Route::get('perfil', [AuthController::class, 'profile']);
        Route::put('perfil', [AuthController::class, 'updateProfile']);
    });

    // Panel Interno: Enrolamientos y Perfil
    Route::prefix('interno')->middleware(['portal:interno', 'role:Trabajador,Administrador'])->group(function () {
        Route::put('perfil', [AuthController::class, 'updateProfile']);
        Route::post('enrolamientos', [EnrolamientoController::class, 'store']);
    });

    // Panel Interno: Administración de Personal
    Route::prefix('interno/personal')->middleware(['portal:interno', 'role:Administrador'])->group(function () {
        Route::get('/', [PersonalController::class, 'index']);
        Route::post('/', [PersonalController::class, 'store']);
        Route::get('/{id}', [PersonalController::class, 'show']);
        Route::put('/{id}', [PersonalController::class, 'update']);
        Route::patch('/{id}/estado', [PersonalController::class, 'toggleEstado']);
        Route::delete('/{id}', [PersonalController::class, 'destroy']);
    });

    // RU 04: Búsqueda y Verificación de Identidad del Cliente
    Route::middleware(['portal:interno', 'role:Trabajador,Administrador'])->group(function () {
        Route::get('clientes', [ClienteController::class, 'index']);
        Route::put('clientes/{cliente}', [ClienteController::class, 'update']);
        Route::put('clientes/{cliente}/detallado', [ClienteController::class, 'updateDetailed']);
        Route::get('clientes/buscar', [ClienteController::class, 'buscar']);
        Route::post('clientes/verificar', [ClienteController::class, 'verificar']);
    });

    // Administración CRUD de Clientes
    Route::middleware(['portal:interno', 'role:Administrador'])->group(function () {
        Route::apiResource('clientes', ClienteController::class)->except(['index', 'update']);
    });
});