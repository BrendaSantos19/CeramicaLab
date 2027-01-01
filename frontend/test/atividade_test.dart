import 'dart:async';
import 'dart:convert';

import 'package:ceramica_lab/screens/learning/leitura.dart';

import 'package:ceramica_lab/services/atividade.dart';
import 'package:ceramica_lab/services/auth_service.dart';

import 'package:ceramica_lab/screens/comunidade.dart';
import 'package:ceramica_lab/screens/learning/conversa.dart';
import 'package:ceramica_lab/screens/learning/guias.dart';
import 'package:ceramica_lab/screens/learning/detalhe_aula.dart';
import 'package:ceramica_lab/screens/learning/missao.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

class Local extends Atividade {
  Local() : super(AuthService('http://127.0.0.1/api'));
  final pedidos = <String>[];
  final etapas = <String>[];
  List<Map<String, dynamic>> historicoChat = [];
  final acabamentosEnviados = <String?>[];
  int fotos = 0;
  bool existe = false;
  bool seguindo = false;
  bool pratica = false;
  List<Map<String, dynamic>>? lista;
  int autor = 1;
  int criadas = 0;
  bool falha = false;
  Completer<void>? espera;
  AuthException? falhaIA;
  bool perderResposta = false;
  @override
  Future<http.Response> enviar(http.BaseRequest pedido) async {
    final rota = pedido.url.path.substring(4);
    pedidos.add('${pedido.method} $rota');
    final body = pedido is http.Request && pedido.bodyBytes.isNotEmpty
        ? jsonDecode(utf8.decode(pedido.bodyBytes))
        : null;
    dynamic dados;
    switch (rota) {
      case '/submissoes':
        if (body == null) {
          dados =
              lista ??
              [
                if (existe)
                  {'id': 5, 'modelo_id': 1, 'estado_geral': 'Em Progresso'},
              ];
        } else {
          expect(body, {'modelo_id': 1});
          if (!existe) criadas++;
          existe = true;
          dados = {
            'conversa_id': 7,
            'repeticao': pratica,
            'data': {
              'id': 5,
              'modelo_id': 1,
              'etapas': [
                for (final tipo in etapas) {'tipo_etapa': tipo, 'pontos': 30},
              ],
            },
          };
        }
      case '/submissoes/5':
        dados = {
          'id': 5,
          'modelo_id': 1,
          'etapas': [
            for (final tipo in etapas) {'tipo_etapa': tipo},
          ],
        };
      case '/uploads':
        final req = pedido as http.MultipartRequest;
        expect(req.fields['tipo_upload'], 'etapa');
        expect(req.files.single.field, 'imagem');
        dados = {
          'data': {'id': ++fotos},
        };
      case '/etapas/avaliar':
        await espera?.future;
        if (falhaIA case final erro?) throw erro;
        dados = {
          'estado': 'avaliada',
          'avaliacao_id': 'teste',
          'feedback': 'Boa forma',
          'melhoria': 'Alisa a base',
          'percentagem': 80,
        };
      case '/etapas':
        expect(body['avaliacao_id'], 'teste');
        expect(body['submissao_id'], 5);
        expect(body['upload_id'], fotos);
        if (falha) throw const AuthException(409);
        acabamentosEnviados.add(body['acabamento']);
        etapas.add(body['tipo_etapa']);
        if (perderResposta) throw TimeoutException('sem resposta');
        dados = {
          'data': {'tipo_etapa': etapas.last, 'pontos': 30},
          'pontuacao_final': etapas.length == 3 ? 90 : null,
        };
      case '/chat/7':
        dados = historicoChat;
      case '/seguir':
        if (pedido.method != 'GET') {
          seguindo = pedido.method == 'POST';
        }
        dados = {
          'seguidos': [if (seguindo) 1],
        };
      case '/posts/3/reportar':
        dados = {};
      case '/posts/3':
        dados = {
          'data': {'legenda': body['legenda']},
        };
      case '/sessao':
        dados = {'id': 2};
      case '/comunidade':
        dados = [
          {
            'id': 3,
            'utilizador_id': autor,
            'nome_autor': 'Ana',
            'total': 2,
            'gostei': false,
            'legenda': 'A minha peça',
          },
        ];
      case '/comunidade/3/comentarios':
        dados = [];
      case '/posts/3/gosto':
        expect(pedido.method, 'DELETE');
        dados = {'total': 2, 'gostei': false};
      case '/comentarios':
        dados = {
          'data': {
            'utilizador_id': 2,
            'nome_autor': 'Maria',
            'texto': body['texto'],
          },
        };
      case '/gostos':
        expect(body['post_id'], 3);
        dados = {'total': 3, 'gostei': true};
      default:
        throw StateError(rota);
    }
    return http.Response.bytes(utf8.encode(jsonEncode(dados)), 200);
  }
}

Future<void> tocar(WidgetTester t, String nome) async {
  final alvo = find.text(nome);
  if (alvo.evaluate().isEmpty) {
    await t.scrollUntilVisible(
      alvo,
      180,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 8,
    );
    await t.pumpAndSettle();
  }
  await Scrollable.ensureVisible(t.element(alvo), alignment: 0.5);
  await t.pumpAndSettle();
  await t.tap(alvo);
  await t.pumpAndSettle();
}

Future<void> montar(WidgetTester t, Local api) async {
  await t.pumpWidget(
    MaterialApp(
      home: Missao(
        api: api,
        modelo: 1,
        titulo: 'Gatinho Sentado',
        concluida: () {},
        escolher: (_) async => base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIW2P4//8/AwAI/AL+KDvqeAAAAABJRU5ErkJggg==',
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Chat separa o aviso e arredonda o histórico longo', (t) async {
    final api = Local()
      ..historicoChat = [
        {
          'remetente': 'IA',
          'mensagem': List.filled(30, 'Molda as orelhas.').join('\n'),
        },
      ];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Conversa(api: api, conversa: 7, submissao: 5)),
      ),
    );
    await t.pumpAndSettle();
    final aviso = find.textContaining('A IA pode cometer erros');
    final lista = find.byType(ListView);
    final recorte = find
        .ancestor(of: lista, matching: find.byType(ClipRRect))
        .first;
    expect(
      t.widget<ClipRRect>(recorte).borderRadius,
      BorderRadius.circular(14),
    );
    expect(
      t.getTopLeft(lista).dy - t.getBottomLeft(aviso).dy,
      greaterThanOrEqualTo(12),
    );
    expect(
      t.getTopLeft(find.byType(TextField)).dy - t.getBottomLeft(lista).dy,
      greaterThanOrEqualTo(16),
    );
    await t.drag(lista, const Offset(0, 100));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'Continuar missão conserva foco, texto e histórico ao abrir o teclado',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(800, 1200);
      addTearDown(t.view.reset);
      final api = Local()..existe = true;
      await t.pumpWidget(
        MaterialApp(
          home: Missao(
            api: api,
            modelo: 1,
            titulo: 'Gatinho Sentado',
            existente: const {'id': 5, 'conversa_id': 7},
            navegar: (_) {},
            concluida: () {},
          ),
        ),
      );
      await t.pumpAndSettle();
      final campo = find.byType(EditableText);
      final pedidos = [...api.pedidos];
      await t.tap(campo);
      await t.pump();
      t.view.viewInsets = const FakeViewPadding(bottom: 360);
      await t.pumpAndSettle();
      expect(t.widget<EditableText>(campo).focusNode.hasFocus, isTrue);
      t.testTextInput.enterText('Como faço as orelhas?');
      await t.pump();
      t.view.resetViewInsets();
      await t.pumpAndSettle();
      expect(find.text('Como faço as orelhas?'), findsOneWidget);
      expect(api.pedidos, pedidos);
    },
  );
  test('Continuar missão filtra conta, etapa e conclusão', () async {
    final api = Local()
      ..lista = [
        for (var i = 1; i <= 5; i++)
          {
            'id': i,
            'modelo_id': i,
            'utilizador_id': i == 5 ? 3 : 2,
            'modelo': {'titulo': 'Modelo $i'},
            'estado_geral': i == 4 ? 'Concluido' : 'Em Progresso',
            'percentagem_conclusao': (i - 1) * 33.33,
          },
      ];
    expect((await api.pendentes(2)).map((p) => p['passo']), [1, 2, 3]);
  });
  testWidgets('Conversa anterior abre em modo de prática', (t) async {
    final api = Local()..pratica = true;
    await montar(t, api);
    expect(find.textContaining('Modo de prática'), findsOneWidget);
    expect(api.pedidos, contains('GET /chat/7'));
  });
  testWidgets('O histórico reúne as tentativas sem criar outra missão', (
    t,
  ) async {
    final api = Local()
      ..lista = [
        for (final i in [3, 5])
          {
            'id': i,
            'modelo_id': 1,
            'modelo': {'titulo': 'Mini Dragao'},
            'conversa_id': 7,
          },
      ];
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Conversas(api))));
    await t.pumpAndSettle();
    expect(find.text('Mini Dragão'), findsOneWidget);
    await tocar(t, 'Mini Dragão');
    expect(api.pedidos, contains('GET /submissoes/5'));
    expect(api.criadas, 0);
    expect(find.text('Chat IA'), findsOneWidget);
    expect(
      t.widget<Leitura>(find.byType(Leitura)).texto,
      contains('Passo 12.'),
    );
  });

  testWidgets('Seguir alterna e o menu de terceiros só permite reportar', (
    t,
  ) async {
    final api = Local();
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Comunidade(api))));
    await t.pumpAndSettle();
    await tocar(t, 'Seguir');
    expect(find.text('Seguir'), findsNothing);
    await tocar(t, 'Deixar de seguir');
    expect(find.text('Seguir'), findsOneWidget);
    await t.tap(find.byTooltip('Opções da publicação'));
    await t.pumpAndSettle();
    expect(find.text('Editar publicação'), findsNothing);
    await tocar(t, 'Reportar');
    await t.enterText(find.byType(TextField), 'Spam');
    await tocar(t, 'Enviar denúncia');
    expect(api.pedidos, contains('POST /posts/3/reportar'));
  });
  testWidgets('Autor edita legenda sem seguir a própria conta', (t) async {
    final api = Local()..autor = 2;
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Comunidade(api))));
    await t.pumpAndSettle();
    expect(find.text('Seguir'), findsNothing);
    await t.tap(find.byTooltip('Opções da publicação'));
    await t.pumpAndSettle();
    expect(find.text('Reportar'), findsNothing);
    await tocar(t, 'Editar publicação');
    await t.enterText(find.byType(TextField), 'Nova legenda');
    await tocar(t, 'Guardar alterações');
    expect(api.pedidos, contains('PATCH /posts/3'));
    expect(find.text('Nova legenda'), findsOneWidget);
  });

  test('Rejeita etapas fora de sequência ou repetidas', () async {
    final api = Local()..existe = true;
    api.etapas.add('Finalizada');
    await expectLater(api.consultar(1, 5), throwsFormatException);
    api.etapas
      ..clear()
      ..addAll(['Moldada', 'Moldada']);
    await expectLater(api.consultar(1, 5), throwsFormatException);
  });
  test('Ordena etapas recebidas e rejeita outro modelo', () async {
    final api = Local()..existe = true;
    api.etapas.addAll(['Seca_Lixada', 'Moldada']);
    final peca = await api.consultar(1, 5);
    expect(peca['etapas'].first['tipo_etapa'], 'Moldada');
    await expectLater(api.consultar(2, 5), throwsFormatException);
  });
  testWidgets('Cancelar publicação não envia dados', (t) async {
    final api = Local();
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Comunidade(api))));
    await t.pumpAndSettle();
    await tocar(t, 'Nova publicação');
    await tocar(t, 'Publicar');
    expect(
      find.text('Escolhe uma fotografia e escreve uma legenda.'),
      findsOneWidget,
    );
    await t.pageBack();
    await t.pumpAndSettle();
    expect(api.pedidos.where((e) => e.startsWith('POST')), isEmpty);
  });
  testWidgets('Não cria outra missão ao retomar a terceira etapa', (t) async {
    final api = Local()..existe = true;
    api.etapas.addAll(['Moldada', 'Seca_Lixada']);
    await montar(t, api);
    expect(find.text('Etapa 3 de 3'), findsOneWidget);
    expect(find.text('Progresso 67% · 60 pontos'), findsOneWidget);
    expect(find.text('30 pontos'), findsNWidgets(2));
    expect(api.criadas, 0);
    expect(api.pedidos, contains('GET /chat/7'));
  });

  TestWidgetsFlutterBinding.ensureInitialized();
  test('Cinco fichas JPEG com doze passos acessíveis', () async {
    expect(Guia.todos.length, 5);
    for (final guia in Guia.todos.values) {
      expect(guia.passos.length, 12);
      expect(guia.leitura, contains('Passo 12.'));
      final bytes = await rootBundle.load('assets/images/${guia.imagem}.jpeg');
      expect(bytes.getUint16(0), 0xffd8);
    }
    expect(Guia.procurar('Mini Dragao')?.imagem, 'guia_dragao');
    expect(Guia.procurar('Outra'), isNull);
  });
  test('Não aceita uma imagem vazia ou maior que 2 MB', () async {
    final api = Local();
    for (final n in [0, 2097153]) {
      await expectLater(
        api.imagem(Uint8List(n), 'etapa'),
        throwsFormatException,
      );
    }
    expect(api.pedidos, isEmpty);
  });
  testWidgets('No telemóvel amplia a ficha e volta ao detalhe', (t) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DetalheAula(
            modelo: const {
              'id': 1,
              'titulo': 'Gatinho Sentado',
              'descricao': 'Exemplo',
              'nivel': {'nome': 'Iniciante'},
              'pontuacao_maxima': 90,
            },
            voltar: () {},
            api: Local(),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await tocar(t, 'Ampliar ficha');
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tocar(t, 'Texto');
    expect(find.text('Materiais'), findsOneWidget);
    await t.scrollUntilVisible(
      find.textContaining('12. '),
      180,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .last,
    );
    expect(find.textContaining('12. '), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Ampliar ficha'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'Bloqueia duplo toque e permite recuperar de quota sem novo upload',
    (t) async {
      final api = Local()
        ..espera = Completer<void>()
        ..falhaIA = const AuthException(429, codigo: 'limite_diario');
      await montar(t, api);
      await tocar(t, 'Enviar foto');
      await tocar(t, 'Escolher fotografia');
      final botao = find.text('Enviar fotografia');
      await t.ensureVisible(botao);
      await t.pumpAndSettle();
      await t.tap(botao);
      await t.tap(botao);
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('A avaliar a peça…'), findsOneWidget);
      expect(
        api.pedidos.where((p) => p == 'POST /etapas/avaliar'),
        hasLength(1),
      );
      api.espera!.complete();
      await t.pumpAndSettle();
      expect(find.textContaining('meia-noite'), findsOneWidget);
      api.falhaIA = const AuthException(422, codigo: 'foto_repetida');
      await tocar(t, 'Enviar fotografia');
      expect(find.textContaining('Fotografia repetida'), findsOneWidget);
      expect(api.fotos, 1);
      expect(api.etapas, isEmpty);
    },
  );
  testWidgets('Recupera confirmação perdida sem repetir a avaliação', (
    t,
  ) async {
    final api = Local()..perderResposta = true;
    await montar(t, api);
    await tocar(t, 'Enviar foto');
    await tocar(t, 'Escolher fotografia');
    await tocar(t, 'Enviar fotografia');
    await tocar(t, 'Confirmar etapa');
    await tocar(t, 'Verificar progresso');
    expect(find.text('Etapa 2 de 3'), findsOneWidget);
    expect(api.etapas, ['Moldada']);
    expect(api.pedidos.where((p) => p == 'POST /etapas/avaliar'), hasLength(1));
  });
  testWidgets('Cria ao começar, regista três etapas e mostra o total', (
    t,
  ) async {
    final api = Local();
    await montar(t, api);
    expect(api.existe, isTrue);
    for (var i = 0; i < 3; i++) {
      await tocar(t, 'Enviar foto');
      await tocar(t, 'Escolher fotografia');
      expect(api.fotos, i);
      expect(find.text('Ao natural'), i == 2 ? findsOneWidget : findsNothing);
      if (i == 2) {
        await tocar(t, 'Pintura');
        await tocar(t, 'Ao natural');
      }
      await tocar(t, 'Enviar fotografia');
      await tocar(t, 'Confirmar etapa');
    }
    expect(api.acabamentosEnviados, [null, null, 'natural']);
    expect(api.etapas, Atividade.tipos);
    expect(api.pedidos.where((p) => p == 'POST /submissoes'), hasLength(1));
    expect(find.textContaining('90 pontos'), findsOneWidget);
  });
  testWidgets(
    'Retoma e confirma progresso depois de falha sem repetir upload',
    (t) async {
      final api = Local()
        ..existe = true
        ..falha = true;
      api.etapas.add('Moldada');
      await montar(t, api);
      expect(find.text('Etapa 2 de 3'), findsOneWidget);
      await tocar(t, 'Enviar foto');
      await tocar(t, 'Escolher fotografia');
      await tocar(t, 'Enviar fotografia');
      await tocar(t, 'Confirmar etapa');
      api.falha = false;
      await tocar(t, 'Verificar progresso');
      await tocar(t, 'Confirmar etapa');
      expect(api.fotos, 1);
      expect(api.etapas, ['Moldada', 'Seca_Lixada']);
      expect(api.criadas, 0);
    },
  );
  testWidgets('Comunidade mostra a publicação e aceita gosto e comentário', (
    t,
  ) async {
    final api = Local();
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Comunidade(api))));
    await t.pumpAndSettle();
    expect(find.text('A minha peça'), findsOneWidget);
    final comentarios = find.widgetWithText(OutlinedButton, 'Comentários');
    expect(comentarios, findsOneWidget);
    expect(find.byIcon(Icons.expand_more), findsNothing);
    expect(
      t.getCenter(find.text('Seguir')).dx,
      greaterThan(t.getCenter(comentarios).dx),
    );
    await tocar(t, 'Comentários');
    expect(find.byIcon(Icons.expand_less), findsNothing);
    await tocar(t, 'Gostos · 2');
    expect(find.text('Gostos · 3'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Muito bonita!');
    await tocar(t, 'Comentários');
    expect(find.byType(TextField), findsNothing);
    await tocar(t, 'Comentários');
    expect(find.text('Muito bonita!'), findsOneWidget);
    final enviar = find.byTooltip('Enviar comentário');
    await t.ensureVisible(enviar);
    await t.tap(enviar);
    await t.pumpAndSettle();
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Maria'), findsOneWidget);
    expect(find.text('Muito bonita!'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    await tocar(t, 'Gostos · 3');
    expect(find.text('Gostos · 2'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
  });
}
