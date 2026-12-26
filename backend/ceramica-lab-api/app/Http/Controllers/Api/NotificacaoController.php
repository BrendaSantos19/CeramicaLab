<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NotificacaoController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $request->validate(['page' => 'sometimes|integer|min:1|max:1000000']);
        $pagina = $request->user()->notificacoes()
            ->orderByDesc('data_criacao')->orderByDesc('id')
            ->paginate(20, ['id', 'tipo', 'mensagem', 'lida', 'data_criacao']);

        return response()->json($pagina)->header('Cache-Control', 'no-store');
    }

    public function naoLidas(Request $request): JsonResponse
    {
        $total = $request->user()->notificacoes()->where('lida', false)->count();

        return response()->json(['nao_lidas' => $total])->header('Cache-Control', 'no-store');
    }

    public function ler(Request $request, string $id): JsonResponse
    {
        abort_if((int) $id > 2147483647, 404);
        $item = $request->user()->notificacoes()->findOrFail($id);
        if (! $item->lida) {
            $item->update(['lida' => true]);
        }

        return response()->json(['id' => $item->id, 'lida' => true]);
    }

    public function lerTodas(Request $request): JsonResponse
    {
        $total = $request->user()->notificacoes()->where('lida', false)->update(['lida' => true]);

        return response()->json(['atualizadas' => $total]);
    }
}
