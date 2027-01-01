<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\EnviarMensagemRequest;
use App\Models\ChatConversa;
use App\Models\ChatMensagem;

use App\Services\AzureOpenAIService;
use App\Services\ContextoChatService;
use App\Models\Utilizador;
use App\Models\UtilizadorSubmissao;
use App\Models\Modelo;
use Illuminate\Support\Facades\DB;
use RuntimeException;

class ChatController extends Controller
{
    public function enviar(
        EnviarMensagemRequest $request,
        AzureOpenAIService $ia,
        ContextoChatService $contexto
    ) {
        $utilizadorId = (int) $request->user()->getKey();

        $pergunta = trim($request->mensagem);

        [$conversa, $peca] = DB::transaction(
            function () use ($request, $utilizadorId) {

                $autor = Utilizador::lockForUpdate()
                    ->findOrFail($utilizadorId);

                $peca = UtilizadorSubmissao::where(
                    'utilizador_id',
                    $autor->id
                )->findOrFail($request->submissao_id);

                Modelo::verificarAcesso(
                    $autor,
                    $peca->modelo_id
                );

                abort_unless(config('services.azure_openai.enabled') === true, 503,
                    'O assistente de IA está temporariamente indisponível.');

                return [
                    ChatConversa::daPeca($peca),
                    $peca
                ];
            }
        );

        $mensagens = $contexto->prepararMensagens(
            $conversa,
            $peca,
            $pergunta
        );

        try {
            $resultado = $ia->conversar(
                $utilizadorId,
                $mensagens
            );

            $respostaIA = $resultado['mensagem'];

        } catch (RuntimeException $e) {

            if ($e->getCode() === 429) {
                return response()->json([
                    'message' => 'Limite de utilização da IA atingido. Tenta mais tarde.'
                ], 429);
            }

            return response()->json([
                'message' => 'Não foi possível obter uma resposta da IA. Tenta novamente.'
            ], 503);

        } catch (\InvalidArgumentException $e) {

            return response()->json([
                'message' => 'Não foi possível processar a mensagem.'
            ], 422);
        }

        DB::transaction(function () use (
            $conversa,
            $pergunta,
            $respostaIA
        ) {
            $conversa->mensagens()->create([
                'remetente' => 'utilizador',
                'mensagem' => $pergunta,
                'data_criacao' => now()
            ]);

            $conversa->mensagens()->create([
                'remetente' => 'IA',
                'mensagem' => $respostaIA,
                'data_criacao' => now()
            ]);
        });

        return response()->json([
            'resposta' => $respostaIA
        ]);
    }

    public function historico($conversaId)
    {
        $autor = request()->user();
        $conversa = ChatConversa::where('utilizador_id', $autor->id)->findOrFail($conversaId);
        $peca = \App\Models\UtilizadorSubmissao::where('utilizador_id', $autor->id)->findOrFail($conversa->submissao_id);
        \App\Models\Modelo::verificarAcesso($autor, $peca->modelo_id);

        return response()->json(
            ChatMensagem::where(
                'conversa_id',
                $conversaId
            )
            ->orderBy('data_criacao')->orderBy('id')
            ->get()
        );
    }
}