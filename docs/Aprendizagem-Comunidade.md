# Aprendizagem e Comunidade

## Âmbito

Flutter e Laravel usam o esquema existente. Ao começar, o servidor cria ou retoma a submissão e associa a conversa da conta para esse modelo. O chat pode usar o Azure OpenAI quando ativado no Laravel. A rota de submissão continua a atribuir avaliações simuladas. O serviço de avaliação visual está isolado da pontuação. A loja fica pendente.

## Arranque Android

Iniciar a API com a configuração habitual. No dispositivo USB, confirmar a ligação com `adb devices` e, se a API usar a porta local 8137, executar `adb reverse tcp:8137 tcp:8137`. Em backend/ceramica-lab-api executar `php tests/percursos.php` para o teste SQLite isolado. Em frontend executar `flutter pub get` e voltar a executar o comando habitual de `flutter run` com os parâmetros de API e autenticação. O plugin de voz exige uma recompilação nativa. Um hot restart não basta. A compilação de depuração sem os parâmetros de autenticação serve para verificar a compilação.

## Verificação sem escrita de conteúdo

1. Abrir uma missão recomendada e uma aula do catálogo. Confirmar título, nível e imagem. As capas antigas permanecem separadas das fichas novas para preservar os enquadramentos.
2. Em Ampliar ficha, aproximar com dois dedos e deslocar. No separador Texto, confirmar os materiais e doze instruções por modelo. Na missão, verificar que o áudio lê o guia completo. O texto acessível em português é uma adaptação das fichas. Para modelos sem ficha reconhecida mantém-se a descrição.
3. Testar Ouvir áudio, Parar áudio e regresso. A leitura usa a voz do sistema em português. Verificar no dispositivo a disponibilidade de voz e a reprodução sem rede.
4. Abrir uma ficha e sair sem começar. No Início, verificar os cartões das missões já em curso. No separador Chat, tocar no modelo abre a última missão sem criar submissão. Comparar o progresso e os pontos com Continuar missão. Cada etapa enviada mostra a pontuação e o feedback disponível.
5. Abrir Comunidade, verificar a opção única de seguimento e os três pontos no rodapé. Na conta do autor só aparece Editar publicação. Nas demais aparece Reportar. Fechar sem confirmar.
6. Repetir em telemóvel e tablet, também em paisagem e com texto aumentado. No iOS falta compilar e validar em macOS com Xcode.

## Verificação com escrita, apenas em ambiente de teste

- Usar conta de demonstração e fotografias de peças sem dados pessoais. Confirmar primeiro a base de dados e o destino de armazenamento do servidor.
- Começar missão envia POST /submissoes. Verificar no Início a etapa 1 mesmo antes da fotografia. Ao voltar ao modelo confirmar a mesma submissão e conversa. Enviar uma imagem até 2 MiB em cada etapa. A ordem é Moldada, Seca_Lixada e Finalizada. Cada fotografia segue por POST /uploads e é associada por POST /etapas.
- Depois da primeira conclusão, repetir o mesmo modelo. Verificar o mesmo histórico, uma nova submissão, feedback nas três etapas e zero pontos em cada etapa e no total desta repetição. Pontos anteriores ficam intactos. Se existirem várias conversas antigas, usa-se a mais antiga, sem apagar ou fundir históricos.
- Pausar a leitura a meio e retomar. O motor pode repetir a palavra atual ou a frase em motores sem eventos de progresso. Preferência local pt-PT e alternativa pt-BR. Parar reinicia a leitura.
- GET /seguir lê os IDs seguidos. PATCH /posts/{id} permite ao autor atualizar a legenda e opcionalmente a imagem. POST /posts/{id}/reportar recebe motivo até 140 caracteres, limita a frequência e regista uma notificação por administrador ativo. Não há painel de moderação novo. Uma denúncia não lida do mesmo remetente para a mesma publicação evita duplicação.
- Em caso de falha de ligação, Verificar progresso consulta o servidor antes de repetir. No mesmo ecrã, um upload confirmado pode ser reutilizado. Se o servidor tiver guardado um ficheiro e a resposta se perder, pode ficar um upload sem associação. A API não oferece uma operação atómica para o conjunto de pedidos.
- As imagens de etapas não são publicadas automaticamente. Publicar cria um upload separado do tipo publicacao e envia a legenda para /posts. A imagem e a legenda são públicas. Validar numa segunda conta o gosto, comentário, seguir e deixar de seguir. Não repetir uma publicação com resposta incerta sem verificar o feed.
- GET /comunidade devolve o nome público, o total e o estado do gosto da conta autenticada. Tocar no coração, reabrir a página e confirmar a cor. Retirar o gosto com DELETE /posts/{id}/gosto e verificar que os outros gostos permanecem. Abrir e recolher os comentários, verificar o rascunho e enviar pelo ícone à direita. GET /comunidade/{id}/comentarios inclui o nome público.
- O catálogo social é devolvido em lista pela API. A lista visual é construída à medida da deslocação. A paginação do servidor fica por tratar caso o volume aumente.

## Verificações locais

Em frontend executar `flutter analyze --no-pub`, `flutter test --no-pub` e `flutter build apk --debug --no-pub`. Os testes de atividade usam respostas locais, sem credenciais, uploads remotos ou gravações na base de dados. A voz, a câmara e o funcionamento real entre contas precisam de validação no equipamento. A versão instalada do flutter_tts emite um aviso de compatibilidade futura com o Kotlin integrado.


## K9.10.6 — Fotografias e avaliação visual

A primeira fotografia é a peça, a segunda é a referência do catálogo e a terceira é uma vista adicional opcional da peça. O serviço rejeita duplicados exatos da primeira imagem. Se a segunda vista também for insuficiente, pede uma substituição sem nota. O acabamento é opcional na etapa final. A pintura e o verniz não são obrigatórios.

O ensaio local no tablet validou a substituição, a vista adicional e o aviso de modelo incorreto com respostas simuladas. A comparação real com referência continua pendente. Os testes automatizados usam respostas HTTP fictícias. O limite de tokens é uma reserva preventiva local e renova-se à meia-noite de Lisboa.

Para atualizar as fichas a partir de frontend, executar `dart run tool/exportar_guias.dart` e `flutter test --no-pub tool/exportar_referencias.dart`. Verificar os cinco recortes antes de guardar as alterações.
