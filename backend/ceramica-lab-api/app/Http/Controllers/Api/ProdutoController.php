<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\CriarProdutoRequest;
use App\Models\Produto;
use App\Models\UtilizadorSubmissao;
use App\Http\Requests\ComprarProdutoRequest;

class ProdutoController extends Controller
{
    public function index()
    {
        return response()->json(
            Produto::where(
                'estado',
                'Disponivel'
            )->get()
        );
    }

    public function store(
        CriarProdutoRequest $request
    )
    {
        $submissao = UtilizadorSubmissao::findOrFail(
            $request->submissao_id
        );

        if (
            $submissao->utilizador_id !=
            $request->utilizador_id
        ) {
            return response()->json([
                'message' =>
                'A submissão não pertence ao utilizador.'
            ], 400);
        }

        $produtoExistente = Produto::where(
            'submissao_id',
            $request->submissao_id
        )->exists();

        if ($produtoExistente) {
            return response()->json([
                'message' =>
                'Esta peça já está anunciada no marketplace.'
            ], 400);
        }

        if (
            $submissao->estado_geral !==
            'Concluido'
        ) {
            return response()->json([
                'message' =>
                'Apenas peças concluídas podem ser vendidas.'
            ], 400);
        }

        $produto = Produto::create([
            'utilizador_id' => $request->utilizador_id,
            'comprador_id' => null,
            'submissao_id' => $request->submissao_id,
            'upload_id' => $request->upload_id,
            'titulo' => $request->titulo,
            'descricao' => $request->descricao,
            'preco_final' => $request->preco_final,
            'custo_envio' => $request->custo_envio,
            'custo_materiais' => $request->custo_materiais,
            'estado' => 'Disponivel',
            'transacao_pagamento_id' => null,
            'estado_moderacao' => 'ativo',
            'data_criacao' => now()
        ]);

        return response()->json([
            'message' => 'Produto criado.',
            'data' => $produto
        ], 201);
    }

    public function show($id)
    {
        return response()->json(
            Produto::findOrFail($id)
        );
    }

    public function update(
        CriarProdutoRequest $request,
        $id
    )
    {
        $produto = Produto::findOrFail($id);

        $produto->update([
            'titulo' => $request->titulo,
            'descricao' => $request->descricao,
            'preco_final' => $request->preco_final,
            'custo_envio' => $request->custo_envio,
            'custo_materiais' => $request->custo_materiais,
            'upload_id' => $request->upload_id
        ]);

        return response()->json([
            'message' => 'Produto atualizado.',
            'data' => $produto
        ]);
    }

    public function destroy($id)
    {
        $produto = Produto::findOrFail($id);

        $produto->delete();

        return response()->json([
            'message' => 'Produto removido.'
        ]);
    }

    public function comprar(
        ComprarProdutoRequest $request,
        $id
    )
    {
        $produto = Produto::findOrFail($id);

        if ($produto->estado !== 'Indisponivel') {
            return response()->json([
                'message' =>
                'Produto indisponível.'
                ], 400);
        }

        $produto->estado = 'Indisponivel';
        
        $produto->comprador_id =
            $request->comprador_id;
        
        $produto->transacao_pagamento_id =
            'MOCK-' . uniqid();

        $produto->save();

        return response()->json([
            'message' =>
            'Compra concluída com sucesso.',
            'transacao' =>
            $produto->transacao_pagamento_id
        ]);
    }

}