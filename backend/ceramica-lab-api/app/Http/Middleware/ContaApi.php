<?php

namespace App\Http\Middleware;

use App\Models\ChatConversa;
use App\Models\Utilizador;
use App\Models\UtilizadorSubmissao;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class ContaApi
{
    public function handle(Request $request, Closure $next): Response
    {
        $conta = $request->user();
        abort_unless($conta instanceof Utilizador && $conta->estado_conta === 'ativo'
            && in_array($conta->perfil, ['artista', 'administrador'], true), 403);

        $id = $conta->getKey();
        $rota = $request->route()->uri();

        if (in_array($rota, ['api/perfil/{id}', 'api/dashboard/{id}', 'api/utilizadores/{id}/temas'], true)) {
            abort_unless((string) $request->route('id') === (string) $id, 404);
        }

        if ($rota === 'api/chat/{id}') {
            ChatConversa::where('utilizador_id', $id)->findOrFail($request->route('id'));
        }

        if (in_array($rota, ['api/etapas', 'api/etapas/avaliar', 'api/chat/enviar', 'api/posts', 'api/produtos', 'api/produtos/{id}'], true)
            && $request->filled('submissao_id')) {
            $request->validate(['submissao_id' => ['integer', 'min:1']]);
            UtilizadorSubmissao::where('utilizador_id', $id)->findOrFail($request->input('submissao_id'));
        }

        // Aceitar clientes antigos, mas nunca usar a identidade indicada no pedido.
        $campo = match ($rota) {
            'api/seguir' => 'seguidor_id',
            'api/produtos/{id}/comprar' => 'comprador_id',
            default => 'utilizador_id',
        };
        if ($request->has($campo)) {
            $request->validate([$campo => ['integer', 'in:'.$id]]);
        }
        $request->merge([$campo => $id]);

        return $next($request);
    }
}

