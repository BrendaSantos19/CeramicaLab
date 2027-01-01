import 'package:ceramica_lab/widgets/capa_modelo.dart';

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ceramica_lab/services/auth_service.dart';
import 'package:ceramica_lab/services/catalogo.dart';
import 'package:ceramica_lab/services/inicio_service.dart';
import 'package:ceramica_lab/screens/home/missoes_recomendadas.dart';

class _Servico extends InicioService {
  _Servico() : super(AuthService('http://127.0.0.1:8137/api'));
  final niveis = <int>[];
  late Future<List<Dados>> Function() resposta;
  @override
  Future<List<Dados>> missoes(ProgressoInicio progresso) {
    niveis.add(progresso.nivelId);
    return resposta();
  }
}

void main() {
  late _Servico api;
  Dados? selecionado;
  final gato = <String, dynamic>{
    'id': 1,
    'titulo': 'Gatinho Sentado',
    'pontuacao_maxima': 90,
  };
  final rosa = <String, dynamic>{
    'id': 2,
    'titulo': 'Rosa Decorativa',
    'pontuacao_maxima': 1,
  };
  setUp(() {
    selecionado = null;
    api = _Servico()..resposta = () async => [gato, rosa];
  });
  Widget pagina({int id = 1}) => MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: MissoesRecomendadas(
          servico: api,
          progresso: ProgressoInicio(
            nome: 'Brenda',
            nivelId: id,
            nivel: NivelInicio.values[id - 1],
            pontos: 0,
          ),
          onAbrir: (m) => selecionado = m,
        ),
      ),
    ),
  );

  testWidgets(
    'Mostra o carregamento e apenas a foto correspondente ao modelo',
    (t) async {
      final pendente = Completer<List<Dados>>();
      api.resposta = () => pendente.future;
      await t.pumpWidget(pagina());
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      pendente.complete([gato, rosa]);
      await t.pumpAndSettle();
      expect(
        t.widgetList<CapaModelo>(find.byType(CapaModelo)).map((c) => c.foto),
        ['missao_gato', 'missao_rosa'],
      );
      expect(find.byIcon(Icons.palette_outlined), findsNothing);
      expect(find.text('Iniciante · Até 90 pontos'), findsOneWidget);
      expect(find.text('Iniciante · Até 1 ponto'), findsOneWidget);
      await t.tap(find.text('Rosa Decorativa'));
      expect(selecionado, same(rosa));
    },
  );
  testWidgets('Sem modelos apresenta uma mensagem sem inventar sugestões', (
    t,
  ) async {
    api.resposta = () async => [];
    await t.pumpWidget(pagina());
    await t.pumpAndSettle();
    expect(find.text('Ainda não há modelos para o teu nível.'), findsOneWidget);
  });
  testWidgets('Repete só as missões depois de uma falha', (t) async {
    api.resposta = () async => throw Exception('Sem rede');
    await t.pumpWidget(pagina());
    await t.pumpAndSettle();
    api.resposta = () async => [gato];
    await t.tap(find.text('Repetir consulta das missões'));
    await t.pumpAndSettle();
    expect(find.text('Gatinho Sentado'), findsOneWidget);
    expect(api.niveis, [1, 1]);
  });
  testWidgets('Reutiliza a consulta e recarrega ao mudar de nível', (t) async {
    await t.pumpWidget(pagina());
    await t.pumpAndSettle();
    await t.pumpWidget(pagina());
    await t.pumpAndSettle();
    api.resposta = () async => [
      {'titulo': 'Raposa Anime', 'pontuacao_maxima': 120},
    ];
    await t.pumpWidget(pagina(id: 2));
    await t.pumpAndSettle();
    expect(api.niveis, [1, 2]);
    expect(find.text('Intermédio · Até 120 pontos'), findsOneWidget);
    expect(find.text('Gatinho Sentado'), findsNothing);
  });
  testWidgets('Limita a três cartões em ecrã estreito com títulos longos', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    api.resposta = () async => [
      gato,
      rosa,
      {'titulo': 'Cogumelos da floresta', 'pontuacao_maxima': 200},
      {'titulo': 'Quarta', 'pontuacao_maxima': 0},
    ];
    await t.pumpWidget(pagina());
    await t.pumpAndSettle();
    expect(find.text('Cogumelos da floresta'), findsOneWidget);
    expect(find.text('Quarta'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
