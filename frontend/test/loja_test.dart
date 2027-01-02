import 'package:ceramica_lab/core/theme/app_theme.dart';
import 'package:ceramica_lab/ensaio_loja.dart' as demo;
import 'package:ceramica_lab/screens/loja.dart';
import 'package:ceramica_lab/services/atividade.dart';
import 'package:ceramica_lab/services/auth_service.dart';
import 'package:ceramica_lab/services/catalogo.dart';
import 'package:ceramica_lab/services/produtos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class ApiLocal extends Atividade {
  ApiLocal() : super(AuthService('http://127.0.0.1/api'));
  int pedidos = 0;
  @override
  Future<dynamic> pedir(String rota, {Dados? dados, String? metodo}) async {
    expect(rota, '/produtos');
    expect(dados, isNull);
    expect(metodo, isNull);
    pedidos++;
    final base = {
      'titulo': 'Vaso',
      'descricao': 'Peça artesanal',
      'preco_final': '12.50',
      'estado': 'Disponivel',
      'estado_moderacao': 'ativo',
      'upload_id': 7,
    };
    return [
      base,
      {...base, 'estado': 'Vendido'},
      {...base, 'estado_moderacao': 'oculto'},
    ];
  }
}

void main() {
  testWidgets('Alinha preços com e sem descrição', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Loja(
            carregar: () async => const [
              PecaLoja('Gato', '', '18 €', null),
              PecaLoja('Rosa', 'Pintada à mão', '10 €', null),
            ],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(
      t.getTopLeft(find.text('18 €')).dy,
      t.getTopLeft(find.text('10 €')).dy,
    );
  });
  test('WhatsApp codifica título e preço e exige número internacional', () {
    const texto = 'Peça & Rosa? 18 €';
    final url = linkWhatsApp('+351900000000', texto);
    expect(url.host, 'wa.me');
    expect(url.path, '/351900000000');
    expect(url.queryParameters['text'], texto);
    expect(() => linkWhatsApp('900000000', texto), throwsFormatException);
  });
  test('Só apresenta peças disponíveis e ativas, em euros', () async {
    final api = ApiLocal();
    final p = (await consultarLoja(api)).single;
    expect(p.preco, '12,50 €');
    expect(p.imagem.toString(), 'http://127.0.0.1/api/imagens/7');
    expect(api.pedidos, 1);
  });
  for (final size in [
    const Size(320, 640),
    const Size(390, 844),
    const Size(686, 1024),
    const Size(1024, 600),
  ]) {
    testWidgets('Loja com vitrine em $size', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(demo.ensaioLoja());
      await t.pumpAndSettle();
      if (size.width >= 390) {
        expect(find.text('Comprar'), findsNWidgets(3));
        expect(
          t.getTopLeft(find.text('Gatinho')).dy,
          t.getTopLeft(find.text('Vaso orgânico')).dy,
        );
      } else {
        expect(find.text('Comprar'), findsNWidgets(2));
      }
      await Scrollable.ensureVisible(
        t.element(find.text('Comprar').first),
        alignment: 0.5,
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Comprar').first);
      await t.pumpAndSettle();
      expect(find.text('Detalhe da peça'), findsOneWidget);
      expect(find.text('1 unidade disponível'), findsOneWidget);
      await t.ensureVisible(find.text('Ampliar fotografia'));
      await t.tap(find.text('Ampliar fotografia'));
      await t.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await t.tap(find.byType(CloseButton));
      await t.pumpAndSettle();
      await t.pageBack();
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      final botao = find.text('Submeter à venda');
      await t.scrollUntilVisible(
        botao,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      await t.tap(botao);
      await t.pumpAndSettle();
      expect(find.text('Vender peça'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('Recupera de erro e atualiza uma lista vazia sem fotografia', (
    t,
  ) async {
    var chamadas = 0;
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Loja(
            carregar: () async {
              chamadas++;
              if (chamadas == 1) throw const FormatException();
              if (chamadas == 2) return [];
              return [const PecaLoja('Peça', 'Sem foto', '20 €', null)];
            },
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Tentar novamente'));
    await t.pumpAndSettle();
    expect(find.text('Ainda não há peças à venda.'), findsOneWidget);
    await t.tap(find.text('Atualizar'));
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
    expect(chamadas, 3);
  });
}
