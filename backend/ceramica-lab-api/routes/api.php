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

use App\Http\Middleware\ContaApi;
use App\Http\Controllers\Api\SessaoController;

use App\Http\Controllers\Api\NotificacaoController;
use App\Http\Controllers\Api\UploadController;

Route::pattern('id', '[1-9][0-9]*');
// Gerar Nonce para autenticação Google
Route::post('/sessao/nonce', [SessaoController::class, 'nonce'])->middleware('throttle:10,1,google-nonce:');
Route::post('/sessao', [SessaoController::class, 'store'])->middleware('throttle:10,1');
Route::get('/imagens/{id}', [UploadController::class, 'publica']);

Route::get('/estatisticas/modelos-por-tema', [ModeloController::class, 'porTema']);
Route::get('/temas', [TemaController::class, 'index']);
Route::get('/modelos', [ModeloController::class, 'index']);
Route::get('/modelos/{id}', [ModeloController::class, 'show']);
Route::get('/posts', [PostController::class, 'index']);
Route::get('/posts/{id}/comentarios', [ComentarioController::class, 'index']);
Route::get('/posts/{id}/gostos', [GostoController::class, 'count']);
Route::get('/produtos', [ProdutoController::class, 'index']);
Route::get('/produtos/{id}', [ProdutoController::class, 'show']);

Route::middleware(['auth:sanctum', ContaApi::class])->group(function () {
    Route::get('/notificacoes', [NotificacaoController::class, 'index']);
    Route::get('/notificacoes/nao-lidas', [NotificacaoController::class, 'naoLidas']);
    Route::patch('/notificacoes/{id}/ler', [NotificacaoController::class, 'ler']);
    Route::patch('/notificacoes/ler-todas', [NotificacaoController::class, 'lerTodas']);

    Route::post('/uploads', [UploadController::class, 'store']);
    Route::get('/uploads/{id}', [UploadController::class, 'show']);
    Route::get('/sessao', [SessaoController::class, 'show']);
    Route::delete('/sessao', [SessaoController::class, 'destroy']);

    Route::get('/medalhas', [PerfilController::class, 'medalhas']);
    Route::get('/perfil/{id}', [PerfilController::class, 'show']);
    Route::put('/perfil/{id}', [PerfilController::class, 'update']);
    Route::post('/utilizadores/{id}/temas', [TemaController::class, 'associar']);
    Route::delete('/utilizadores/{id}/temas', [TemaController::class, 'remover']);
    Route::get('/submissoes', [SubmissaoController::class, 'index']);
    Route::get('/submissoes/{id}', [SubmissaoController::class, 'show']);
    Route::post('/submissoes', [SubmissaoController::class, 'store']);
    Route::post('/etapas/avaliar', [SubmissaoEtapaController::class, 'avaliar']);
    Route::post('/etapas', [SubmissaoEtapaController::class, 'store']);
    Route::get('/dashboard/{id}', [DashboardController::class, 'show']);
    Route::post('/chat/enviar', [ChatController::class, 'enviar']);
    Route::get('/chat/{id}', [ChatController::class, 'historico']);
    Route::patch('/posts/{id}', [PostController::class, 'editar']);
    Route::post('/posts/{id}/reportar', [PostController::class, 'reportar'])->middleware('throttle:5,1');
    Route::post('/posts', [PostController::class, 'store']);
    Route::post('/comentarios', [ComentarioController::class, 'store']);
    Route::get('/comunidade', [PostController::class, 'comunidade']);
    Route::get('/comunidade/{id}/comentarios', [ComentarioController::class, 'comunidade']);
    Route::delete('/posts/{id}/gosto', [GostoController::class, 'remover']);
    Route::post('/gostos', [GostoController::class, 'store']);
    Route::get('/seguir', [SeguirController::class, 'index']);
    Route::post('/seguir', [SeguirController::class, 'seguir']);
    Route::delete('/seguir', [SeguirController::class, 'deixarSeguir']);
    Route::get('/pecas-para-venda', [ProdutoController::class, 'elegiveis']);
    Route::post('/produtos/sugerir-preco', [ProdutoController::class, 'sugerirPreco'])->middleware('throttle:5,1,precos:');
    Route::get('/produtos/{id}/contacto', [ProdutoController::class, 'contacto'])->middleware('throttle:10,1,contactos:');
    Route::post('/produtos/{id}/vendas', [ProdutoController::class, 'vender']);
    Route::get('/meus-anuncios', [ProdutoController::class, 'meus']);
    Route::post('/produtos', [ProdutoController::class, 'store']);
    Route::put('/produtos/{id}', [ProdutoController::class, 'update']);
    Route::delete('/produtos/{id}', [ProdutoController::class, 'destroy']);
    Route::put('/produtos/{id}/comprar', [ProdutoController::class, 'comprar']);
});
