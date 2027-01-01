<?php

namespace App\Services;

use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Http;
use RuntimeException;

class AzureOpenAIService
{
    public function __construct(private readonly ConsumoIAService $consumo) {}

    public function conversar(int $utilizadorId, array $mensagens): array
    {
        return $this->pedir($utilizadorId, $mensagens);
    }

    private function pedir(
        int $utilizadorId,
        array $mensagens,
        ?array $formato = null
    ): array {
        $config = config('services.azure_openai');

        if (($config['enabled'] ?? false) !== true) {
            throw new RuntimeException(
                'O serviço de IA está desativado.'
            );
        }

        if (
            ! preg_match('~^https://[a-z0-9-]+\.(openai\.azure\.com|services\.ai\.azure\.com)/?$~iD', $config['endpoint'] ?? '') ||
            ($config['max_tokens'] ?? 0) < 1 ||
            ($config['timeout'] ?? 0) < 1 ||
            blank($config['key']) ||
            blank($config['deployment'])
        ) {
            throw new RuntimeException(
                'O serviço de IA não está configurado.'
            );
        }

        $endpoint = rtrim($config['endpoint'], '/');

        $url = $endpoint.'/openai/v1/chat/completions';

        // O PHP local pode precisar do mesmo conjunto de certificados usado pelo Blob Storage.
        $ca = config('uploads.ca');
        $verificar = is_string($ca) && trim($ca) !== '' ? $ca : true;
        if ($verificar !== true && (! is_file($verificar) || ! is_readable($verificar))) {
            throw new RuntimeException('Ficheiro de certificados do Azure indisponível.');
        }

        if ($formato === null) {
            $mensagens = $this->prepararMensagens($mensagens);
            $reserva = $config['max_tokens'] + 16;
            foreach ($mensagens as $mensagem) {
                $reserva += strlen($mensagem['content']) + 16;
            }
            $tipo = 'chat';
        } else {
            $reserva = $config['max_tokens'] + strlen($mensagens[0]['content'])
                    + strlen(json_encode($formato, JSON_THROW_ON_ERROR));
            $quantidade = 0;
            foreach ($mensagens[1]['content'] as $parte) {
                if ($parte['type'] === 'text') {
                    $reserva += strlen($parte['text']) + 16;
                } elseif ($parte['type'] === 'image_url'
                    && ($parte['image_url']['detail'] ?? null) === 'low') {
                    $quantidade++;
                    $reserva += 4096;
                } else {
                    throw new RuntimeException('Conteúdo visual não suportado.');
                }
            }
            if ($quantidade < 1 || $quantidade > 3) {
                throw new RuntimeException('Quantidade de imagens inválida.');
            }
            $tipo = 'imagem';
        }
        $this->consumo->reservar($utilizadorId, $tipo, $reserva);

        try {
            $resposta = Http::withoutRedirecting()
                ->withOptions(['verify' => $verificar])
                ->withHeaders([
                    'api-key' => $config['key'],
                ])
                ->acceptJson()
                ->connectTimeout(10)
                ->timeout($config['timeout'])
                ->post($url, [
                    'model' => $config['deployment'],
                    'messages' => $mensagens,
                    'max_completion_tokens' => $config['max_tokens'],
                    ...($formato === null ? [] : ['response_format' => $formato]),
                ]);

        } catch (ConnectionException) {
            throw new RuntimeException(
                'Não foi possível estabelecer ligação com a IA.'
            );
        }

        if ($resposta->failed()) {
            $mensagem = match ($resposta->status()) {
                400 => 'Pedido inválido para o serviço de IA.',
                401, 403 => 'Falha de autenticação ou autorização da IA.',
                404 => 'Implantação da IA não encontrada.',
                429 => 'Limite de utilização da IA atingido.',
                default => 'Serviço de IA temporariamente indisponível.',
            };

            throw new RuntimeException($mensagem, $resposta->status());
        }

        if (! $resposta->successful()) {
            throw new RuntimeException(
                'Resposta inesperada do serviço de IA.'
            );
        }

        if ($formato !== null && (
            $resposta->json('choices.0.finish_reason') !== 'stop'
            || filled($resposta->json('choices.0.message.refusal'))
        )) {
            throw new RuntimeException('A avaliação não foi concluída. Não atribuir pontos.');
        }

        $conteudo = $resposta->json('choices.0.message.content');

        if (! is_string($conteudo) || trim($conteudo) === '') {
            throw new RuntimeException(
                'A IA não devolveu uma resposta válida.'
            );
        }

        return [
            'mensagem' => trim($conteudo),

            'tokens_entrada' => $resposta->json(
                'usage.prompt_tokens'
            ),

            'tokens_saida' => $resposta->json(
                'usage.completion_tokens'
            ),

            'tokens_total' => $resposta->json(
                'usage.total_tokens'
            ),
        ];
    }

    public function avaliarFotografia(
        int $utilizadorId,
        string $titulo,
        string $nivel,
        string $etapa,
        array $imagem,
        ?string $acabamento = null,
        bool $comparar = false,
        ?array $adicional = null
    ): array {
        $criterios = app(CriteriosAvaliacaoService::class);
        $respostas = app(RespostaAvaliacaoService::class);
        $ficha = app(GuiaModeloService::class)->instrucoes($titulo);
        $contexto = $criterios->prepararContexto(
            $titulo, $nivel, $etapa, $acabamento
        );

        $sistema = $criterios->instrucoesGerais()
            ."\n".$respostas->instrucoes()
            ."\nA ficha é uma referência. Avalia só a etapa indicada."
            ."\nSe a foto não puder ser aproveitada, usa nova_fotografia.";

        $visual = app(ImagemIAService::class)->criarMensagem(
            $contexto."\nFicha do modelo:\n".$ficha,
            $imagem
        );

        if ($comparar) {
            $referencia = app(ReferenciaModeloService::class)->obter($titulo);
            $exemplo = app(ImagemIAService::class)->criarMensagem(
                'Imagem B — referência do catálogo. Não a avalies.',
                $referencia
            );

            $visual['content'][0]['text'] .= "\nImagem A — vista principal da peça do utilizador.";
            array_push($visual['content'], ...$exemplo['content']);

            $sistema .= <<<'REGRAS'

            Avalia a peça em A e, quando existir, também a vista C. B é apenas a referência.
            Compara forma, posição e elementos estruturais visíveis, respeitando a etapa.
            Não atribuas à peça detalhes que só apareçam em B.
            Não exijas cópia exata, a mesma cor, pintura, verniz, escala, pose da câmara ou fundo.
            Nas duas primeiras etapas ignora o acabamento final de B.
            Fundamenta o feedback num detalhe visível da peça do utilizador. Não inventes defeitos.
            Se a imagem A for inutilizável, usa nova_fotografia.
            A referência nunca conta como segunda vista do utilizador.
            Se a peça já estiver terminada, apresenta alterações irreversíveis apenas
            como sugestões para uma próxima peça. Não sugiras lixar a pintura acabada.
            REGRAS;
        }

        if ($adicional !== null) {
            if (! $comparar) {
                throw new \InvalidArgumentException('A vista C requer a referência B.');
            }
            $vista = app(ImagemIAService::class)->criarMensagem(
                'Imagem C — outra vista da mesma peça do utilizador.',
                $adicional
            );
            if ($imagem['data_url'] === $adicional['data_url']) {
                throw new \InvalidArgumentException('Escolhe uma fotografia diferente.');
            }
            array_push($visual['content'], ...$vista['content']);
            $sistema .= "\nJá recebeste duas vistas da peça. Usa A e C em conjunto."
                .' Se ainda não conseguires avaliar, usa nova_fotografia.'
                .' Nunca peças uma terceira vista.';
        } else {
            $sistema .= "\nSe a fotografia servir mas faltar uma vista essencial, usa fotografia_adicional.";
        }

        $retorno = $this->pedir($utilizadorId, [
            ['role' => 'system', 'content' => $sistema],
            $visual,
        ], $respostas->formato($etapa));

        $dados = $respostas->validar($retorno['mensagem'], $etapa);

        if ($adicional !== null && $dados['estado'] === 'fotografia_adicional') {
            $dados['estado'] = 'nova_fotografia';
            $dados['feedback'] = 'Ainda não foi possível avaliar a peça com estas duas vistas.';
            $dados['melhoria'] = 'Recomeça com uma fotografia nítida da peça inteira, com boa luz.';
        }

        return [
            'avaliacao' => $dados,
            'percentagem' => $respostas->percentagem($dados, $etapa),
            'tokens_total' => $retorno['tokens_total'],
        ];
    }

    private function prepararMensagens(array $mensagens): array
    {
        if (! array_is_list($mensagens) || ($mensagens[array_key_last($mensagens)]['role'] ?? null) !== 'user') {
            throw new \InvalidArgumentException('A última mensagem deve ser do utilizador.');
        }

        $sistema = [];
        if (($mensagens[0]['role'] ?? null) === 'system') {
            $sistema[] = array_shift($mensagens);
        }
        $historico = array_slice($mensagens, -10);
        $resultado = [];
        foreach ([...$sistema, ...$historico] as $i => $mensagem) {
            $papel = $mensagem['role'] ?? null;
            $texto = $mensagem['content'] ?? null;
            $permitidos = $i < count($sistema) ? ['system'] : ['user', 'assistant'];
            $maximo = $papel === 'user' ? 1000 : 4000;

            if (! in_array($papel, $permitidos, true) || ! is_string($texto) ||
                ! mb_check_encoding($texto, 'UTF-8') || blank($texto) || mb_strlen($texto) > $maximo) {
                throw new \InvalidArgumentException('Mensagem inválida ou demasiado longa.');
            }
            $resultado[] = ['role' => $papel, 'content' => $texto];
        }

        return $resultado;
    }
}
