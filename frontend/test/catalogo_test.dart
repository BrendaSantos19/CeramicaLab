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
          'nivel': {'nome': 'Iniciante'},
          'pontuacao_maxima': 90,
          'descricao': 'Descrição',
        },
    ];
  }
}

class AuthExemplo extends AuthService {
  AuthExemplo() : super('http://127.0.0.1:8137/api');

  String? utilizador;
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

void main() {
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

    expect(find.text('Brenda Google'), findsOneWidget);
    expect(find.text('Login Google'), findsNothing);
  });

  testWidgets('entra com Microsoft', (tester) async {
    await abrirLogin(tester, AuthExemplo());

    await tester.ensureVisible(find.text('Login Microsoft'));
    await tester.tap(find.text('Login Microsoft'));
    await tester.pumpAndSettle();

    expect(find.text('Brenda Microsoft'), findsOneWidget);
  });

  testWidgets('restaura uma sessão válida', (tester) async {
    final auth = AuthExemplo();
    auth.utilizador = 'Brenda';

    await tester.pumpWidget(CeramicaLab(api: Exemplo(), auth: auth));

    await tester.pumpAndSettle();

    expect(find.text('Brenda'), findsOneWidget);
    expect(find.text('Começar'), findsNothing);
  });

  testWidgets('termina sessão', (tester) async {
    final auth = AuthExemplo();
    auth.utilizador = 'Brenda';

    await tester.pumpWidget(CeramicaLab(api: Exemplo(), auth: auth));

    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Terminar sessão'));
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
    await tester.pumpWidget(
      MaterialApp(
        home: CatalogoPage(api: Exemplo(), nome: 'Brenda', onLogout: () {}),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(find.text('Peça Animais'), findsOneWidget);

    await tester.tap(find.text('Flores'));
    await tester.pumpAndSettle();

    expect(find.text('Peça Animais'), findsNothing);

    await tester.tap(find.text('Peça Flores'));
    await tester.pumpAndSettle();

    expect(find.text('Descrição'), findsOneWidget);
  });
}
