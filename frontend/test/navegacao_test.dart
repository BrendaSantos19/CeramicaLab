import 'package:ceramica_lab/navigation/navegacao.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final tamanho in [
    const Size(390, 844),
    const Size(686, 1024),
    const Size(1024, 600),
  ]) {
    testWidgets('Navegação e perfil em $tamanho', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = tamanho;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final area = const OndasConteudo().getClip(tamanho);
      for (final x in [0.08, 0.34, 0.66, 0.94]) {
        final dx = tamanho.width * x;
        expect(area.contains(Offset(dx, 0)), isFalse);
        expect(area.contains(Offset(dx, 20)), isTrue);
        expect(area.contains(Offset(dx, tamanho.height - 20)), isTrue);
        expect(area.contains(Offset(dx, tamanho.height)), isFalse);
      }
      expect(area.contains(Offset(tamanho.width * .08, 8)), isTrue);
      expect(area.contains(Offset(tamanho.width * .34, 8)), isFalse);
      expect(
        area.contains(Offset(tamanho.width * .12, tamanho.height - 8)),
        isTrue,
      );
      expect(
        area.contains(Offset(tamanho.width * .4, tamanho.height - 8)),
        isFalse,
      );
      bool saiu = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Navegacao(
            loja: const Text('Peças à venda'),
            nome: 'Brenda',
            sair: () {
              saiu = true;
            },
            aSair: false,
            catalogo: const Text('Modelos'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tocar(String nome) async {
        await tester.tap(find.text(nome));
        await tester.pumpAndSettle();
      }

      await tocar('Aprender');
      expect(find.text('Modelos'), findsOneWidget);
      await tocar('Chat');
      expect(find.text('Chat em desenvolvimento'), findsOneWidget);
      await tocar('Comunidade');
      await tocar('Loja');
      expect(find.text('Peças à venda'), findsOneWidget);
      await tester.tap(find.byTooltip('Início'));
      await tester.pumpAndSettle();
      expect(find.text('Explorar aprendizagem'), findsOneWidget);
      await tocar('Meu perfil');
      await tocar('Terminar sessão');
      expect(saiu, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
