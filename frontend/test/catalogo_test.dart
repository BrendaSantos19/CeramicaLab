import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ceramica_lab/catalogo.dart';
import 'package:ceramica_lab/main.dart';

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
  testWidgets('apresenta os dois fornecedores', (tester) async {
    await tester.pumpWidget(CeramicaLab(api: Exemplo()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar com Google'), findsOneWidget);
    expect(find.text('Entrar com Microsoft'), findsOneWidget);
  });
  testWidgets('repete, filtra e abre uma peça', (tester) async {
    await tester.pumpWidget(CeramicaLab(api: Exemplo()));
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
