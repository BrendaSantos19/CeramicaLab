import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:ceramica_lab/screens/perfil/recortar_foto.dart';
import 'package:ceramica_lab/screens/perfil/editar_perfil.dart';
import 'package:ceramica_lab/screens/perfil/medalhas_perfil.dart';
import 'package:ceramica_lab/screens/perfil/perfil_screen.dart';
import 'package:ceramica_lab/services/auth_service.dart';
import 'package:ceramica_lab/services/perfil_service.dart';
import 'package:ceramica_lab/services/inicio_service.dart';
import 'package:ceramica_lab/screens/home/score_card.dart';
import 'package:ceramica_lab/screens/home/level_card.dart';
import 'package:ceramica_lab/screens/home/botao_notificacoes.dart';
import 'package:ceramica_lab/services/notificacoes_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Api extends AuthService {
  _Api() : super('http://127.0.0.1:8137/api');
  final pedidos = <String>[];
  int conta = 7;
  bool expirou = false;
  int? foto;
  Map? enviado;
  @override
  Future<Map> api(
    String metodo, {
    String caminho = '/sessao',
    String? token,
    Map? body,
  }) async {
    if (metodo == 'PUT') {
      expect(token, 'simulado');
      expect(caminho, '/perfil/7');
      enviado = body;
      return {
        'data': {'id': conta},
      };
    }
    expect(metodo, 'GET');
    expect(token, 'simulado');
    pedidos.add(caminho);
    return switch (caminho) {
      '/medalhas' =>
        expirou
            ? {}
            : {
                'data': [
                  {
                    'id': 1,
                    'nome': 'Primeira',
                    'score_necessario': 100,
                    'desbloqueada': true,
                    'data_atribuicao': '2026-01-02T12:00:00Z',
                  },
                  {
                    'id': 2,
                    'nome': 'Segunda',
                    'score_necessario': 500,
                    'desbloqueada': false,
                  },
                ],
              },
      '/sessao' => {'id': 7},
      '/perfil/7' =>
        expirou
            ? {}
            : {
                'id': conta,
                'nome': 'Ana',
                'nivel': {'nome': 'Intermedio'},
                'pontuacao_total': 530,
                'upload_id': foto,
                'temas': [
                  {'id': 2, 'nome': 'Flores'},
                ],
              },
      '/dashboard/7' => {'medalhas': 2},
      '/notificacoes/nao-lidas' => {'nao_lidas': 0},
      '/notificacoes?page=1' => {'data': [], 'last_page': 1, 'current_page': 1},
      _ => throw StateError(caminho),
    };
  }
}

void main() {
  late _Api api;
  late PerfilService servico;
  setUp(() {
    api = _Api();
    servico = _Servico(api);
    FlutterSecureStorage.setMockInitialValues({api.chave: 'simulado'});
  });
  test(
    'Perfil usa apenas a conta autenticada e preserva os valores reais',
    () async {
      final p = await servico.carregar();
      expect(p.nome, 'Ana');
      expect(p.temas.single.nome, 'Flores');
      expect(p.pontos, 530);
      expect(p.nivel, NivelInicio.intermedio);
      expect(p.totalMedalhas, 2);
      expect(await servico.fotografia(p), isNull);
      expect(api.pedidos, ['/sessao', '/perfil/7', '/dashboard/7']);
    },
  );
  test('Preserva o identificador da fotografia privada', () async {
    api.foto = 45;
    expect((await servico.carregar()).uploadId, 45);
  });
  test('Recusa um perfil de outra conta', () async {
    api.conta = 8;
    await expectLater(servico.carregar(), throwsFormatException);
  });
  test('Recusa sessão expirada ou ausente', () async {
    api.expirou = true;
    await expectLater(servico.carregar(), throwsA(isA<AuthException>()));
    FlutterSecureStorage.setMockInitialValues({});
    await expectLater(servico.carregar(), throwsA(isA<AuthException>()));
    expect(api.pedidos.length, 2);
  });
  test('Distingue medalhas atribuídas e bloqueadas', () async {
    final lista = await servico.medalhas();
    expect(lista.first.desbloqueada, isTrue);
    expect(lista.first.data, DateTime.utc(2026, 1, 2, 12));
    expect(lista.last.desbloqueada, isFalse);
    expect(lista.last.data, isNull);
    expect(lista.last.pontos, 500);
  });
  test('Medalhas exigem sessão válida', () async {
    api.expirou = true;
    await expectLater(servico.medalhas(), throwsA(isA<AuthException>()));
  });
  test('Envia só os campos editados sem email', () async {
    final p = await servico.carregar();
    await servico.atualizar(p, nome: ' Ana Maria ');
    expect(api.enviado, {'nome': 'Ana Maria'});
    await servico.atualizar(p, uploadId: 45);
    expect(api.enviado, {'upload_id': 45});
  });
  test('Recusa alteração vazia e resposta de outra conta', () async {
    final p = await servico.carregar();
    await expectLater(servico.atualizar(p), throwsArgumentError);
    expect(api.enviado, isNull);
    api.conta = 8;
    await expectLater(
      servico.atualizar(p, nome: 'Maria'),
      throwsFormatException,
    );
  });
  testWidgets('Nível e pontuação alinhada à direita', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              LevelCard(nivelAtual: NivelInicio.iniciante),
              ScoreCard(pontos: 530),
            ],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('O seu nível atual'), findsOneWidget);
    expect(find.text('Pontuação'), findsOneWidget);
    expect(t.getTopRight(find.text('530 pontos')).dx, greaterThan(650));
  });
  testWidgets('Painel vazio ocupa menos de metade do ecrã', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BotaoNotificacoes(servico: NotificacoesService(api)),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Notificações'));
    await t.pumpAndSettle();
    expect(find.text('Sem notificações.'), findsOneWidget);
    expect(t.getSize(find.byType(BottomSheet)).height, lessThan(300));
  });
  for (final tamanho in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(686, 1097),
    const Size(1097, 686),
    const Size(640, 320),
  ]) {
    testWidgets('Perfil adaptado a $tamanho', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = tamanho;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      var saiu = false;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PerfilScreen(
              servico: servico,
              nome: 'Ana',
              sair: () => saiu = true,
              aSair: false,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final tablet = tamanho.shortestSide >= 600;
      final foto = find.byType(ClipOval);
      expect(t.getSize(foto).width, tablet ? 140 : 96);
      expect(t.getTopLeft(foto).dy, lessThanOrEqualTo(40));
      expect(
        t.getSize(find.byType(ScoreCard)).width,
        tablet
            ? 610
            : tamanho.width == 390
            ? 338
            : (tamanho.width - 32).clamp(0, 520),
      );
      expect(
        t.widget<Text>(find.text('Intermédio')).style!.fontSize,
        tablet ? 18 : 14,
      );
      await t.ensureVisible(find.text('Flores'));
      await t.pumpAndSettle();
      expect(find.text('Flores').hitTestable(), findsOneWidget);
      final sair = find.text('Terminar sessão');
      expect(
        find.ancestor(of: sair, matching: find.byType(SingleChildScrollView)),
        findsWidgets,
      );
      expect(
        t.getTopLeft(sair).dy,
        greaterThan(t.getBottomLeft(find.text('Flores')).dy),
      );
      await t.ensureVisible(sair);
      await t.pumpAndSettle();
      await t.tap(sair);
      expect(saiu, isTrue);
      expect(t.takeException(), isNull);
    });
  }
  for (final nome in ['Primeira', 'Segunda']) {
    testWidgets('Cartão e detalhes da medalha $nome', (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: MedalhasPerfil(servico: servico)),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('1/2'), findsOneWidget);
      expect(find.byIcon(Icons.lock), findsOneWidget);
      await t.tap(find.text(nome));
      await t.pumpAndSettle();
      expect(find.text('Requisito'), findsOneWidget);
      expect(
        find.text(nome == 'Primeira' ? 'Conquistada' : 'Bloqueada'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Conquistada em'),
        nome == 'Primeira' ? findsOneWidget : findsNothing,
      );
      await t.tap(find.text('Fechar'));
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });
  }
  testWidgets('Editar recusa nome vazio e envia só o nome corrigido', (
    t,
  ) async {
    final perfil = await servico.carregar();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<bool>(
                context: context,
                builder: (_) => EditarPerfil(perfil: perfil, servico: servico),
              ),
              child: const Text('Editar'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Editar'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), ' ');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(api.enviado, isNull);
    expect(find.text('Indica o teu nome.'), findsOneWidget);
    await t.enterText(find.byType(TextField), ' Ana Íris ');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(api.enviado, {'nome': 'Ana Íris'});
    expect(find.byType(EditarPerfil), findsNothing);
  });
  testWidgets('Guarda e mostra o novo nome sem sair do perfil', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PerfilScreen(
            servico: servico,
            nome: 'Ana',
            sair: () {},
            aSair: false,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.getTopRight(find.text('Intermédio')).dx, greaterThan(550));
    await t.tap(find.text('Editar perfil'));
    await t.pumpAndSettle();
    expect(t.getSize(find.byType(TextField)).width, greaterThan(390));
    await t.enterText(find.byType(TextField), 'Ana Maria');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.text('Ana Maria'), findsOneWidget);
    expect(find.text('Perfil atualizado com sucesso.'), findsOneWidget);
  });
  testWidgets('Recorta uma foto horizontal, ajusta zoom e exporta PNG', (
    t,
  ) async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(const Color(0xffcc6633), ui.BlendMode.src);
    final picture = recorder.endRecording();
    final imagem = picture.toImageSync(600, 300);
    addTearDown(imagem.dispose);
    Uint8List? bytes;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                bytes = await Navigator.push<Uint8List>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RecortarFoto(imagem: imagem),
                  ),
                );
              },
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Abrir'));
    await t.pumpAndSettle();
    await t.tap(find.byType(Slider));
    await t.pumpAndSettle();
    expect(t.widget<Slider>(find.byType(Slider)).value, greaterThan(1));
    await t.drag(find.byType(ClipOval), const Offset(60, 0));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await t.tap(find.text('Usar fotografia'));
      for (int i = 0; i < 100 && bytes == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await t.pumpAndSettle();
    expect(bytes, isNotNull);
    expect(bytes!.length, lessThan(2097152));
    final png = ByteData.sublistView(bytes!);
    expect(png.getUint32(16), 512);
    expect(png.getUint32(20), 512);
  });
}

class _Servico extends PerfilService {
  const _Servico(super.auth);
  @override
  Future<List<Map<String, dynamic>>> temasDisponiveis() async => [
    {'id': 2, 'nome': 'Flores'},
  ];
}
