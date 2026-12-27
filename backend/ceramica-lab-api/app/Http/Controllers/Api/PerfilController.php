<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\AtualizarPerfilRequest;
use App\Models\Medalha;
use App\Models\UtilizadorMedalha;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PerfilController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $perfil = $request->user()->load([
            'nivel',
            'temas' => fn ($q) => $q->orderBy('tema.nome'),
        ]);
        $perfil->temas->each->makeHidden('pivot');

        return response()->json($perfil)->header('Cache-Control', 'no-store');
    }

    public function medalhas(Request $request): JsonResponse
    {
        $obtidas = UtilizadorMedalha::where('utilizador_id', $request->user()->id)
            ->get()->keyBy('medalha_id');

        $lista = Medalha::orderBy('score_necessario')->orderBy('id')->get()
            ->map(function (Medalha $medalha) use ($obtidas) {
                $registo = $obtidas->get($medalha->id);

                return [
                    'id' => $medalha->id,
                    'nome' => $medalha->nome,
                    'descricao' => $medalha->descricao,
                    'criterio_desbloqueio' => $medalha->criterio_desbloqueio,
                    'score_necessario' => $medalha->score_necessario,
                    'icone' => $medalha->icone,
                    'desbloqueada' => $registo !== null,
                    'data_atribuicao' => $registo?->data_atribuicao?->toISOString(),
                ];
            });

        return response()->json(['data' => $lista])->header('Cache-Control', 'no-store');
    }

    public function update(AtualizarPerfilRequest $request): JsonResponse
    {
        $utilizador = $request->user();
        $utilizador->update($request->safe()->only(['nome', 'upload_id']));

        return response()->json([
            'message' => 'Perfil atualizado com sucesso.',
            'data' => $utilizador,
        ]);
    }
}
