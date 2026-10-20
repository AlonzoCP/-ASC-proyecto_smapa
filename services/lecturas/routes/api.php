<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\ClienteController;
use App\Http\Controllers\CuentaController;
use App\Http\Controllers\TicketController;
use App\Http\Controllers\MedidorController;
use App\Http\Controllers\LecturaController;
use App\Http\Controllers\FacturaController;
use App\Http\Controllers\PagoController;
use App\Http\Controllers\ConvenioPagoController;
use App\Http\Controllers\SuscripcionPagoController;
use App\Http\Controllers\OrdenCorteController;
use App\Http\Controllers\NotificacionController;
use App\Http\Controllers\ReporteController;
use App\Http\Controllers\PersonalController;
use App\Http\Controllers\EnrolamientoController;

// -------------------------------------------------------------
// Rutas Públicas
// -------------------------------------------------------------
Route::get('/ping', function () {
    return response()->json([
        'status' => 'ok',
        'message' => 'Backend SMAPA Comercial operativo'
    ]);
});

Route::prefix('auth')->group(function () {
    Route::post('/cliente/login', [AuthController::class, 'clienteLogin']);
    Route::post('/interno/login', [AuthController::class, 'internoLogin']);
});

Route::get('/health', function () {
    try {
        \Illuminate\Support\Facades\DB::connection()->getPdo();
        return response()->json(['status' => 'ok', 'node' => gethostname(), 'db' => 'up']);
    } catch (\Throwable $e) {
        return response()->json(['status' => 'error', 'node' => gethostname(), 'db' => 'down'], 503);
    }
});
    
// -------------------------------------------------------------
// Rutas Protegidas mediante Token (Sanctum)
// -------------------------------------------------------------
Route::middleware(['auth:sanctum'])->group(function () {

    // Información del usuario autenticado y Cierre de Sesión
    Route::get('/me', [AuthController::class, 'profile']);
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::put('/perfil', [AuthController::class, 'updateProfile']);

    Route::prefix('portal')->middleware(['portal:cliente', 'role:Cliente'])->group(function () {
        Route::get('/cliente/me', [AuthController::class, 'profile']);
    });

    Route::prefix('portal')->middleware(['portal:interno', 'role:Trabajador,Administrador'])->group(function () {
        Route::get('/interno/me', [AuthController::class, 'profile']);
    });

    // =========================================================
    // Sucursal Virtual: contrato exclusivo para Clientes
    // =========================================================
    Route::prefix('cliente')->middleware(['portal:cliente', 'role:Cliente'])->group(function () {
        Route::get('perfil', [AuthController::class, 'profile']);
        Route::put('perfil', [AuthController::class, 'updateProfile']);
        Route::get('cuentas', [CuentaController::class, 'index']);
        Route::get('cuentas/{id}', [CuentaController::class, 'show']);
        Route::get('cuentas/{id}/consumos', [ReporteController::class, 'historialConsumos']);
        Route::get('facturas', [FacturaController::class, 'index']);
        Route::get('facturas/{id}', [FacturaController::class, 'show']);
        Route::get('pagos', [PagoController::class, 'index']);
        Route::post('pagos', [PagoController::class, 'registrarPago']);
        Route::post('convenios', [ConvenioPagoController::class, 'crearConvenio']);
        Route::get('tickets', [TicketController::class, 'index']);
        Route::post('tickets', [TicketController::class, 'store']);
        Route::get('tickets/estado/{numero_ticket}', [TicketController::class, 'consultarEstado']);
        Route::get('tickets/{id}', [TicketController::class, 'show']);
        Route::get('notificaciones', [NotificacionController::class, 'index']);
        Route::get('cortes', [OrdenCorteController::class, 'index']);
    });

    // =========================================================
    // Panel Interno: tickets operativos
    // =========================================================
    Route::prefix('interno')->middleware(['portal:interno', 'role:Trabajador,Administrador'])->group(function () {
        Route::put('perfil', [AuthController::class, 'updateProfile']);
        Route::post('enrolamientos', [EnrolamientoController::class, 'store']);
        Route::get('tickets', [TicketController::class, 'index']);
        Route::get('tickets/{id}', [TicketController::class, 'show']);
        Route::patch('tickets/{id}', [TicketController::class, 'update']);
        Route::patch('tickets/{id}/asignar', [TicketController::class, 'asignar']);
        Route::patch('tickets/{id}/resolver', [TicketController::class, 'resolver']);
    });

    // =========================================================
    // Panel Interno: administración de personal
    // =========================================================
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
        Route::get('medidores/buscar', [MedidorController::class, 'buscar']);
        Route::get('clientes', [ClienteController::class, 'index']);
        Route::put('clientes/{cliente}', [ClienteController::class, 'update']);
        Route::put('clientes/{cliente}/detallado', [ClienteController::class, 'updateDetailed']);
        Route::get('clientes/buscar', [ClienteController::class, 'buscar']);
        Route::post('clientes/verificar', [ClienteController::class, 'verificar']);
    });

    // =========================================================
    // 1. Rutas exclusivas para Administradores
    // =========================================================
    Route::middleware(['portal:interno', 'role:Administrador'])->group(function () {
        // CRUD de Clientes (el Administrador puede administrar todo el sistema)
        Route::apiResource('clientes', ClienteController::class)->except(['index', 'update']);
    });

    // =========================================================
    // 2. Rutas para Trabajadores y Administradores (Módulo Operativo)
    // =========================================================
    Route::middleware(['portal:interno', 'role:Trabajador,Administrador'])->group(function () {
        Route::apiResource('cuentas', CuentaController::class);
        Route::apiResource('medidores', MedidorController::class);
        Route::apiResource('lecturas', LecturaController::class);

        // RU 21 y RU 22: Facturacion y Ajustes/Notas de Crédito
        Route::post('facturas/generar', [FacturaController::class, 'generarFactura']);
        Route::patch('facturas/{id}/anular', [FacturaController::class, 'anularConNotaCredito']);

        // RU 05 y RU 06: Asignación y Monitoreo de Incidencias/Tickets
        Route::patch('tickets/{id}/asignar', [TicketController::class, 'asignar']);
        Route::patch('tickets/{id}/resolver', [TicketController::class, 'resolver']);

        // RU 09 y RU 10: Altas y Bajas de Servicio
        Route::post('cuentas/alta', [CuentaController::class, 'altaServicio']);
        Route::post('cuentas/{id}/baja', [CuentaController::class, 'bajaServicio']);

        // RU 02, RU 15, RU 16 y RU 28: Reportes y Sucursal Virtual
        Route::get('reportes/dashboard', [ReporteController::class, 'dashboardKpis']);

        // RU 27, RU 17 y RU 25: Corte por Morosidad y Notificaciones Masivas
        Route::post('cortes/generar', [OrdenCorteController::class, 'generarOrdenCorte']);
        Route::post('notificaciones/enviar', [NotificacionController::class, 'enviar']);

        // // RU 30: Administración del Parque de Medidores e Historial
        Route::apiResource('medidores', MedidorController::class);
        Route::post('medidores/{id}/reemplazar', [MedidorController::class, 'reemplazar']);
        Route::patch('medidores/{id}/calibrar', [MedidorController::class, 'calibrar']);
        Route::get('medidores/{id}/historial', [MedidorController::class, 'historial']);
    });

    // =========================================================
    // 3. Rutas accesibles por Todos los Perfiles Autenticados 
    //    (Clientes, Trabajadores y Administradores)
    // =========================================================
    Route::middleware(['role:Cliente,Trabajador,Administrador'])->group(function () {
        // Tickets de soporte/consultas y Suscripciones de pago (Portal Virtual/Atención)
        Route::apiResource('tickets', TicketController::class);
        Route::apiResource('suscripciones-pago', SuscripcionPagoController::class);
        
        // RU 21 y RU 22: Facturacion y Ajustes/Notas de Crédito
        Route::apiResource('facturas', FacturaController::class)->only(['index', 'show']);

        // RU 05 y RU 06: Asignación y Monitoreo de Incidencias/Tickets
        Route::get('tickets/estado/{numero_ticket}', [TicketController::class, 'consultarEstado']);

        // RU 02, RU 15, RU 16 y RU 28: Reportes y Sucursal Virtual
        Route::get('cuentas/{id}/consumos', [ReporteController::class, 'historialConsumos']);

        // RU 24 y RU 26: Pagos, Convenios y Reposición
        Route::get('pagos', [PagoController::class, 'index']);
        Route::post('pagos/registrar', [PagoController::class, 'registrarPago']);
        Route::post('convenios/crear', [ConvenioPagoController::class, 'crearConvenio']);

        // RU 27, RU 17 y RU 25: Corte por Morosidad y Notificaciones Masivas
        Route::get('cortes', [OrdenCorteController::class, 'index']);
        Route::get('notificaciones', [NotificacionController::class, 'index']);
    });

});