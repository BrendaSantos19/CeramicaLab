<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\CriarSubmissaoRequest;
use App\Models\UtilizadorSubmissao;
use App\Models\Utilizador;
use App\Models\ChatConversa;
use Illuminate\Support\Facades\DB;

class SubmissaoController extends Controller
{
    public function index()
    {
        $id = request()->user()->getKey();
        $pecas = UtilizadorSubmissao::with(['utilizador', 'modelo'])->where('utilizador_id', $id)
            ->whereIn('modelo_id', \App\Models\Modelo::permitidos(request()->user()))->get();
        $conversas = ChatConversa::where('utilizador_id', $id)->orderBy('id')->get(['id', 'submissao_id']);
        $modelos = $pecas->pluck('modelo_id', 'id');
        $porModelo = [];
        foreach ($conversas as $conversa) {
            $modelo = $modelos->get($conversa->submissao_id);
            if ($modelo !== null) {
                $porModelo[$modelo] ??= $conversa->id;
            }
        }
        foreach ($pecas as $peca) {
            $peca->conversa_id = $porModelo[$peca->modelo_id] ?? null;
        }

        return response()->json($pecas);
    }

    public function store(
        CriarSubmissaoRequest $request
    ) {
        $dados = $request->validated();
        $dados['utilizador_id'] = $request->user()->getKey();
        return DB::transaction(function () use ($dados) {
            $artista = Utilizador::lockForUpdate()->findOrFail($dados['utilizador_id']);
            \App\Models\Modelo::verificarAcesso($artista, $dados['modelo_id']);
            $tentativas = UtilizadorSubmissao::where('utilizador_id', $artista->id)
                ->where('modelo_id', $dados['modelo_id']);
            $ativa = (clone $tentativas)->where('estado_geral', 'Em Progresso')->latest('id')->first();
            $repeticao = (clone $tentativas)->where('estado_geral', 'Concluido')->exists();
            $submissao = $ativa ?? UtilizadorSubmissao::create([
            'utilizador_id' => $dados['utilizador_id'],
            'modelo_id' => $dados['modelo_id'],
            'estado_geral' => 'Em Progresso',
            'pontuacao_final' => null,
            'percentagem_conclusao' => 0,
            'data_submissao' => now(),
        ]);

            $conversa = ChatConversa::daPeca($submissao);
            return response()->json([
                'data' => $submissao->load('etapas'),
                'conversa_id' => $conversa->id,
                'repeticao' => $repeticao,
                'retomada' => $ativa !== null,
            ], $ativa ? 200 : 201);
        }, 3);
    }

    public function show($id)
    {
        return response()->json(
            UtilizadorSubmissao::with([
                'utilizador',
                'modelo',
                'etapas',
            ])->where('utilizador_id', request()->user()->id)
                ->whereIn('modelo_id', \App\Models\Modelo::permitidos(request()->user()))->findOrFail($id)
        );
    }
}
