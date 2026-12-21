<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\EnviarMensagemRequest;
use App\Models\ChatConversa;
use App\Models\ChatMensagem;

class ChatController extends Controller
{
    public function enviar(
        EnviarMensagemRequest $request
    )
    {
        $conversa = ChatConversa::firstOrCreate([
            'utilizador_id' => $request->utilizador_id,
            'submissao_id' => $request->submissao_id
        ], [
            'data_criacao' => now()
        ]);

        ChatMensagem::create([
            'conversa_id' => $conversa->id,
            'remetente' => 'utilizador',
            'mensagem' => $request->mensagem,
            'data_criacao' => now()
        ]);

        $respostaIA =
            'Esta é uma resposta mock da IA.';

        ChatMensagem::create([
            'conversa_id' => $conversa->id,
            'remetente' => 'IA',
            'mensagem' => $respostaIA,
            'data_criacao' => now()
        ]);

        return response()->json([
            'resposta' => $respostaIA
        ]);
    }

    public function historico($conversaId)
    {
        ChatConversa::findOrFail($conversaId);

        return response()->json(
            ChatMensagem::where(
                'conversa_id',
                $conversaId
            )
            ->orderBy('data_criacao')
            ->get()
        );
    }
}