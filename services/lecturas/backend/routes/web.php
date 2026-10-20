<?php

use Illuminate\Support\Facades\Route;

// Ruta base opcional para verificar la raíz
Route::get('/', function () {
    return response()->json([
        'backend' => 'API Backend SMAPA Comercial',
        'status' => 'online'
    ]);
});