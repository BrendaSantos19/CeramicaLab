import 'dart:convert';
import 'dart:typed_data';

import 'package:ceramica_lab/ensaio_fotografia.dart' show Ensaio;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIW2P4//8/AwAI/AL+KDvqeAAAAABJRU5ErkJggg==',
  );
  Future<void> tocar(WidgetTester t, String nome) async {
    final alvo = find.text(nome);
    await t.ensureVisible(alvo);
    await t.pumpAndSettle();
    await t.tap(alvo);
    await t.pumpAndSettle();
  }

  testWidgets('Cancelar preserva a foto e adicionar permite só duas vistas', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 780);
    addTearDown(t.view.reset);
    final fila = <Uint8List?>[null, png];
    await t.pumpWidget(
      MaterialApp(home: Ensaio(selecionar: () async => fila.removeAt(0))),
    );
    await t.pumpAndSettle();
    await tocar(t, 'Adicionar fotografia');
    expect(find.byType(Image), findsOneWidget);
    await tocar(t, 'Adicionar fotografia');
    expect(find.byType(Image), findsNWidgets(2));
    expect(find.text('Vista adicional'), findsOneWidget);
    expect(find.text('Adicionar fotografia'), findsNothing);
    expect(t.takeException(), isNull);
  });
  for (final caso in ['Substituir', 'Modelo incorreto']) {
    testWidgets('$caso mantém só a fotografia escolhida', (t) async {
      await t.pumpWidget(
        MaterialApp(home: Ensaio(selecionar: () async => png)),
      );
      await t.pumpAndSettle();
      await tocar(t, caso);
      await tocar(t, 'Substituir fotografia');
      expect(t.widget<Image>(find.byType(Image)).image, isA<MemoryImage>());
      expect(find.text('Vista adicional'), findsNothing);
    });
  }

  testWidgets('Bloqueia imagem excessiva e repetida', (t) async {
    final original = await t.runAsync(
      () => rootBundle.load('assets/images/missao_gato.png'),
    );
    final fila = [Uint8List(2097153), original!.buffer.asUint8List()];
    await t.pumpWidget(
      MaterialApp(home: Ensaio(selecionar: () async => fila.removeAt(0))),
    );
    await t.pumpAndSettle();
    await tocar(t, 'Adicionar fotografia');
    expect(find.text('Escolhe uma imagem até 2 MB.'), findsOneWidget);
    await tocar(t, 'Adicionar fotografia');
    expect(find.text('Escolhe uma fotografia diferente.'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });
}
