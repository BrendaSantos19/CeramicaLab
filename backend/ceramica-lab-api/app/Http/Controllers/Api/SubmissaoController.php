<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\CriarSubmissaoRequest;
use App\Models\UtilizadorSubmissao;

class SubmissaoController extends Controller
{
    public function index()
    {
        return response()->json(
            UtilizadorSubmissao::with([
                'utilizador',
                'modelo',
            ])->where('utilizador_id', request()->user()->id)->get()
        );
    }

    public function store(
        CriarSubmissaoRequest $request
    ) {
        $dados = $request->validated();
        $submissao = UtilizadorSubmissao::create([
            'utilizador_id' => $dados['utilizador_id'],
            'modelo_id' => $dados['modelo_id'],
            'estado_geral' => 'Em Progresso',
            'pontuacao_final' => null,
            'percentagem_conclusao' => 0,
            'data_submissao' => now(),
        ]);

        return response()->json([
            'message' => 'Submissão criada com sucesso.',
            'data' => $submissao,
        ], 201);
    }

    public function show($id)
    {
        return response()->json(
            UtilizadorSubmissao::with([
                'utilizador',
                'modelo',
                'etapas',
            ])->where('utilizador_id', request()->user()->id)->findOrFail($id)
        );
    }
}
