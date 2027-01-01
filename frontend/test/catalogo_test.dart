import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ceramica_lab/screens/home/level_card.dart';
import 'package:ceramica_lab/services/inicio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ceramica_lab/services/catalogo.dart';
import 'package:ceramica_lab/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ceramica_lab/services/auth_service.dart';

class Exemplo extends Catalogo {
  int pedidos = 0;
  @override
  Future<List<Dados>> modelos() async {
    if (pedidos++ == 0) throw Exception('Sem rede');
    return [
      for (final t in ['Flores', 'Animais'])
        {
          'titulo': 'Peça $t',
          'tema': {'nome': t},
          'nivel': {'nome': t == 'Animais' ? 'Especialista' : 'Iniciante'},
          'pontuacao_maxima': 90,
          'descricao': 'Descrição da peça',
        },
    ];
  }
}

class AuthExemplo extends AuthService {
  AuthExemplo() : super('http://127.0.0.1:8137/api');

  String? utilizador;
  bool falhaPainel = false;
  @override
  Future<Map> api(
    String metodo, {
    String caminho = '/sessao',
    String? token,
    Map? body,
  }) async {
    expect(metodo, 'GET');
    if (caminho == '/modelos?nivel=1') {
      expect(token, isNull);
      return {
        'data': [
          {
            'id': 7,
            'titulo': 'Gatinho Sentado',
            'nivel': {'nome': 'Iniciante'},
            'tema': {'nome': 'Animais'},
            'descricao': 'Modelar um gatinho',
            'pontuacao_maxima': 90,
          },
        ],
      };
    }
    expect(token, 'sessao-teste');
    if (caminho == '/sessao') return {'id': 19, 'nivel_id': 1};
    expect(caminho, '/dashboard/19');
    if (falhaPainel) throw Exception('Sem rede');
    return {
      'utilizador': utilizador,
      'nivel': 'Iniciante',
      'pontuacao_total': 42,
    };
  }

  bool terminou = false;
  bool falhaRestauracao = false;

  @override
  Future<String?> restaurar() async {
    if (falhaRestauracao) {
      throw Exception('Sem ligação');
    }

    return utilizador;
  }

  @override
  Future<String> entrarGoogle() async {
    utilizador = 'Brenda Google';
    return utilizador!;
  }

  @override
  Future<String> entrarMicrosoft() async {
    utilizador = 'Brenda Microsoft';
    return utilizador!;
  }

  @override
  Future<void> sair() async {
    terminou = true;
    utilizador = null;
  }
}

Future<void> abrirLogin(WidgetTester tester, AuthExemplo auth) async {
  await tester.pumpWidget(CeramicaLab(api: Exemplo(), auth: auth));

  await tester.pumpAndSettle();

  await tester.ensureVisible(find.text('Começar'));
  await tester.tap(find.text('Começar'));
  await tester.pumpAndSettle();
}

Future<void> verificarInicioEPerfil(WidgetTester tester) async {
  expect(
    tester.widget<LevelCard>(find.byType(LevelCard)).nivelAtual,
    NivelInicio.iniciante,
  );
  await tester.scrollUntilVisible(
    find.text('42 pontos'),
    150,
    scrollable: find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.text('42 pontos'), findsOneWidget);
  await tester.tap(find.text('Meu perfil'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(
    () => FlutterSecureStorage.setMockInitialValues({
      AuthExemplo().chave: 'sessao-teste',
    }),
  );

  testWidgets(
    'Início recupera a ligação, abre a missão e navega para Aprender',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(686, 1024);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final auth = AuthExemplo()
        ..utilizador = 'Brenda'
        ..falhaPainel = true;
      final api = Exemplo();
      await tester.pumpWidget(CeramicaLab(api: api, auth: auth));
      await tester.pumpAndSettle();
      expect(
        find.text('Não foi possível carregar o progresso.'),
        findsOneWidget,
      );
      auth.falhaPainel = false;
      await tester.tap(find.text('Tentar novamente'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Gatinho Sentado'));
      await tester.tap(find.text('Gatinho Sentado'));
      await tester.pumpAndSettle();
      expect(find.text('Modelar um gatinho'), findsOneWidget);
      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();
      expect(api.pedidos, 0);
      await tester.ensureVisible(find.text('Explorar aprendizagem'));
      await tester.tap(find.text('Explorar aprendizagem'));
      await tester.pumpAndSettle();
      expect(api.pedidos, 1);
      await tester.tap(find.text('Tentar novamente'));
      await tester.pumpAndSettle();
      expect(find.text('Peça Flores'), findsOneWidget);
    },
  );
  testWidgets('apresenta as boas-vindas sem sessão', (tester) async {
    final api = Exemplo();

    await tester.pumpWidget(CeramicaLab(api: api, auth: AuthExemplo()));

    await tester.pumpAndSettle();

    expect(find.text('Começar'), findsOneWidget);
    expect(find.text('FAQ'), findsOneWidget);
    expect(api.pedidos, 0);
  });

  testWidgets('apresenta os dois fornecedores', (tester) async {
    await abrirLogin(tester, AuthExemplo());

    expect(find.text('Login Google'), findsOneWidget);
    expect(find.text('Login Microsoft'), findsOneWidget);
  });

  testWidgets('regressa às boas-vindas', (tester) async {
    await abrirLogin(tester, AuthExemplo());

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Começar'), findsOneWidget);
  });

  testWidgets('entra com Google', (tester) async {
    await abrirLogin(tester, AuthExemplo());

    await tester.ensureVisible(find.text('Login Google'));
    await tester.tap(find.text('Login Google'));
    await tester.pumpAndSettle();

    await verificarInicioEPerfil(tester);
    expect(find.text('Brenda Google'), findsOneWidget);
    expect(find.text('Login Google'), findsNothing);
  });

  testWidgets('entra com Microsoft', (tester) async {
    await abrirLogin(tester, AuthExemplo());

    await tester.ensureVisible(find.text('Login Microsoft'));
    await tester.tap(find.text('Login Microsoft'));
    await tester.pumpAndSettle();

    await verificarInicioEPerfil(tester);
    expect(find.text('Brenda Microsoft'), findsOneWidget);
  });

  testWidgets('restaura uma sessão válida', (tester) async {
    final auth = AuthExemplo();
    auth.utilizador = 'Brenda';

    await tester.pumpWidget(CeramicaLab(api: Exemplo(), auth: auth));

    await tester.pumpAndSettle();

    await verificarInicioEPerfil(tester);
    expect(find.text('Brenda'), findsOneWidget);
    expect(find.text('Começar'), findsNothing);
  });

  testWidgets('termina sessão', (tester) async {
    final auth = AuthExemplo();
    auth.utilizador = 'Brenda';

    await tester.pumpWidget(CeramicaLab(api: Exemplo(), auth: auth));

    await tester.pumpAndSettle();

    await tester.tap(find.text('Meu perfil'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Terminar sessão'));
    await tester.pumpAndSettle();

    expect(auth.terminou, isTrue);
    expect(find.text('Começar'), findsOneWidget);
  });

  testWidgets('permite repetir a verificação de sessão', (tester) async {
    final auth = AuthExemplo();
    auth.falhaRestauracao = true;

    await tester.pumpWidget(CeramicaLab(api: Exemplo(), auth: auth));

    await tester.pumpAndSettle();

    expect(
      find.text('Não foi possível verificar a sua sessão.'),
      findsOneWidget,
    );

    auth.falhaRestauracao = false;

    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(find.text('Começar'), findsOneWidget);
  });

  testWidgets('repete, filtra e abre uma peça', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final api = Exemplo();
    await tester.pumpWidget(
      MaterialApp(
        home: CatalogoPage(
          auth: AuthExemplo()..utilizador = 'Brenda',
          api: api,
          nome: 'Brenda',
          onLogout: () {},
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(api.pedidos, 0);
    await tester.tap(find.text('Aprender'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    final lista = find.byType(ListView);
    await tester.scrollUntilVisible(
      find.text('Peça Animais'),
      100,
      scrollable: find
          .descendant(of: lista, matching: find.byType(Scrollable))
          .first,
      maxScrolls: 8,
    );
    await tester.pumpAndSettle();
    expect(find.text('Peça Animais'), findsOneWidget);
    expect(find.text('Bloqueado'), findsOneWidget);
    await tester.ensureVisible(find.text('Peça Animais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Peça Animais'));
    await tester.pumpAndSettle();
    expect(find.text('Voltar'), findsNothing);
    await tester.drag(lista, const Offset(0, 800));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Flores'));
    await tester.pumpAndSettle();

    expect(find.text('Peça Animais'), findsNothing);

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aprender'));
    await tester.pumpAndSettle();
    expect(api.pedidos, 2);
    expect(find.text('Peça Animais'), findsNothing);
    await tester.ensureVisible(find.text('Peça Flores'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Peça Flores'));
    await tester.pumpAndSettle();

    expect(find.text('Descrição da peça'), findsOneWidget);
    expect(find.text('Ouvir áudio'), findsOneWidget);
    expect(find.text('Começar missão'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Voltar'), findsNothing);
    expect(find.text('Peça Flores'), findsOneWidget);
    expect(find.text('Peça Animais'), findsNothing);
    expect(api.pedidos, 2);
  });
  testWidgets(
    'Mantém tema, nível e posição e fecha a aula ao mudar de separador',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(686, 650);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final api = Exemplo()..pedidos = 1;
      await t.pumpWidget(
        MaterialApp(
          home: CatalogoPage(
            auth: AuthExemplo()..utilizador = 'Ana',
            api: api,
            nome: 'Ana',
            onLogout: () {},
          ),
        ),
      );
      await t.pumpAndSettle();
      Future<void> tocar(String nome) async {
        final alvo = find.text(nome);
        await Scrollable.ensureVisible(t.element(alvo), alignment: 0.5);
        await t.pumpAndSettle();
        await t.tap(alvo);
        await t.pumpAndSettle();
      }

      await tocar('Aprender');
      await tocar('Flores');
      await tocar('Iniciante');
      final alvo = find.text('Peça Flores');
      await Scrollable.ensureVisible(t.element(alvo), alignment: 0.5);
      await t.pumpAndSettle();
      double deslocamento() => Scrollable.of(t.element(alvo)).position.pixels;
      final lista = Scrollable.of(t.element(alvo)).position;
      lista.jumpTo(lista.maxScrollExtent);
      await t.pumpAndSettle();
      final anterior = deslocamento();
      expect(anterior, greaterThan(0));
      await t.tap(alvo);
      await t.pumpAndSettle();
      await tocar('Voltar');
      expect(deslocamento(), closeTo(anterior, 1));
      Scrollable.of(t.element(alvo)).position.jumpTo(0);
      await t.pumpAndSettle();
      for (final nome in ['Flores', 'Iniciante']) {
        expect(
          t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, nome)).selected,
          isTrue,
        );
      }
      await tocar('Peça Flores');
      await tocar('Chat');
      expect(find.text('Conversas'), findsOneWidget);
      await tocar('Aprender');
      expect(find.text('Voltar'), findsNothing);
      expect(api.pedidos, 2);
    },
  );
}
