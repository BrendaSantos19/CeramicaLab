import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ceramica_lab/widgets/capa_modelo.dart';
import 'package:ceramica_lab/core/utils/texto_catalogo.dart';

void main() {
  testWidgets('Cada modelo mostra a sua ficha, sem ícones provisórios', (
    t,
  ) async {
    const titulos = [
      'Gatinho Sentado',
      'Rosa Decorativa',
      'Raposa Anime',
      'Mini Dragao',
      'Coruja Realista',
    ];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              for (final titulo in titulos)
                SizedBox(
                  width: 150,
                  height: 126,
                  child: CapaModelo(fotoModelo(titulo)),
                ),
            ],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(Image), findsNWidgets(5));
    expect(find.byIcon(Icons.palette_outlined), findsNothing);
    expect(
      t.widgetList<CapaModelo>(find.byType(CapaModelo)).map((c) => c.foto),
      [
        'missao_gato',
        'missao_rosa',
        'missao_raposa',
        'missao_dragao',
        'missao_coruja',
      ],
    );
    expect(t.takeException(), isNull);
  });
}
