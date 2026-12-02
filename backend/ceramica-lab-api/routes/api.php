<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\TemaController;
use App\Http\Controllers\Api\ModeloController;
use App\Http\Controllers\Api\PerfilController;

Route::get('/temas', [TemaController::class, 'index']);

Route::get('/modelos', [ModeloController::class, 'index']);
Route::get('/modelos/{id}', [ModeloController::class, 'show']);

Route::get('/perfil/{id}', [PerfilController::class, 'show']);
