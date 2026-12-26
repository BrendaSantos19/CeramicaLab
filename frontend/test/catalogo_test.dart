import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ceramica_lab/services/catalogo.dart';
import 'package:ceramica_lab/main.dart';
import 'package:material_ui/material_ui.dart';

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

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('apresenta o ecrã de boas-vindas', (tester) async {
    final api = Exemplo();

    await tester.pumpWidget(CeramicaLab(api: api));
    await tester.pumpAndSettle();

    expect(find.text('Começar'), findsOneWidget);
    expect(find.text('Quem Somos'), findsOneWidget);
    expect(find.text('FAQ'), findsOneWidget);
    expect(find.text('Política de Privacidade'), findsOneWidget);

    expect(api.pedidos, 0);
  });

  testWidgets('abre o ecrã de autenticação', (tester) async {
    final api = Exemplo();

    await tester.pumpWidget(CeramicaLab(api: api));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Começar'));
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();

    expect(find.text('Login Microsoft'), findsOneWidget);
    expect(find.text('Login Google'), findsOneWidget);
    expect(find.text('Começar'), findsNothing);

    expect(api.pedidos, 0);
  });

  testWidgets('permite regressar às boas-vindas', (tester) async {
    await tester.pumpWidget(CeramicaLab(api: Exemplo()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Começar'));
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Começar'), findsOneWidget);
  });

  testWidgets('apresenta os fornecedores no catálogo', (tester) async {
    await tester.pumpWidget(MaterialApp(home: CatalogoPage(api: Exemplo())));

    await tester.pumpAndSettle();

    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Entrar com Google'), findsOneWidget);
    expect(find.text('Entrar com Microsoft'), findsOneWidget);
  });

  testWidgets('repete, filtra e abre uma peça', (tester) async {
    await tester.pumpWidget(MaterialApp(home: CatalogoPage(api: Exemplo())));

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
