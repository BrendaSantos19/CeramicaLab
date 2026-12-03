<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\TemaController;
use App\Http\Controllers\Api\ModeloController;
use App\Http\Controllers\Api\PerfilController;
use App\Http\Controllers\Api\SubmissaoController;
use App\Http\Controllers\Api\SubmissaoEtapaController;
use App\Http\Controllers\Api\DashboardController;
use App\Http\Controllers\Api\ChatController;
use App\Http\Controllers\Api\PostController;
use App\Http\Controllers\Api\ComentarioController;
use App\Http\Controllers\Api\GostoController;
use App\Http\Controllers\Api\SeguirController;
use App\Http\Controllers\Api\ProdutoController;

Route::get('/temas', [TemaController::class, 'index']);

Route::get('/modelos', [ModeloController::class, 'index']);
Route::get('/modelos/{id}', [ModeloController::class, 'show']);

Route::get('/perfil/{id}', [PerfilController::class, 'show']);

Route::put('/perfil/{id}', [PerfilController::class, 'update']);

Route::post('/utilizadores/{id}/temas', [TemaController::class, 'associar']);

Route::delete('/utilizadores/{id}/temas', [TemaController::class, 'remover']);

Route::get('/submissoes', [SubmissaoController::class, 'index']);

Route::get('/submissoes/{id}', [SubmissaoController::class, 'show']);

Route::post('/submissoes', [SubmissaoController::class, 'store']);

Route::post('/etapas', [SubmissaoEtapaController::class, 'store']);

Route::get('/dashboard/{id}', [DashboardController::class, 'show']);

Route::post('/chat/enviar', [ChatController::class, 'enviar']);

Route::get('/chat/{id}', [ChatController::class, 'historico']);

Route::get('/posts', [PostController::class, 'index']);

Route::post('/posts', [PostController::class, 'store']);

Route::get('/posts/{id}/comentarios', [ComentarioController::class, 'index']);

Route::post('/comentarios', [ComentarioController::class, 'store']);

Route::post('/gostos', [GostoController::class, 'store']);

Route::get('/posts/{id}/gostos', [GostoController::class, 'count']);

Route::post('/seguir', [SeguirController::class, 'seguir']);

Route::delete('/seguir', [SeguirController::class, 'deixarSeguir']);

Route::get('/produtos', [ProdutoController::class, 'index']);

Route::post('/produtos', [ProdutoController::class, 'store']);

Route::get('/produtos/{id}', [ProdutoController::class, 'show']);

Route::put('/produtos/{id}', [ProdutoController::class, 'update']);

Route::delete('/produtos/{id}', [ProdutoController::class, 'destroy']);

Route::put('/produtos/{id}/reservar', [ProdutoController::class, 'reservar']);

Route::put('/produtos/{id}/comprar', [ProdutoController::class, 'comprar']);