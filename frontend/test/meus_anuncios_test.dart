import 'package:ceramica_lab/screens/meus_anuncios.dart';
import 'package:ceramica_lab/services/produtos.dart';
import 'package:ceramica_lab/services/auth_service.dart';
import 'package:ceramica_lab/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

void main() {
  test('Contacto e stock parcial em ensaio', () async {
    expect(numeroValido('+35176539'), isFalse);
    expect(numeroValido('+351900000000'), isTrue);
    expect(emailValido('teste@'), isFalse);
    expect(
      linkEmail('teste@example.org', 'Peça & Rosa').queryParameters['body'],
      'Peça & Rosa',
    );
    final api = LojaLocal(AuthService('http://127.0.0.1/api'));
    await submeterAnuncio(
      api,
      peca: 1,
      upload: 1,
      titulo: 'Gato',
      descricao: '',
      materiais: 0,
      portes: 0,
      preco: 500,
      quantidade: 3,
      email: 'teste@example.org',
    );
    final a = api.anuncios.values.single;
    final url = '/produtos/${a["id"]}';
    await api.pedir('$url/aprovar', dados: {});
    await api.pedir('$url/vendas', dados: {'quantidade': 2, 'anterior': 3});
    expect(a['quantidade'], 1);
    expect((await consultarLoja(api)).first.quantidade, 1);
    expect(await consultarLoja(api), hasLength(4));
    expect(estadoAnuncio(a), 'Disponível');
    await api.pedir('$url/vendas', dados: {'quantidade': 1, 'anterior': 1});
    expect(estadoAnuncio(a), 'Vendido');
    expect(await consultarLoja(api), hasLength(3));
    expect(await pecasParaVenda(api), hasLength(2));
  });
  test('Respeita moderação e disponibilidade', () {
    for (final e in {
      'ativo': 'Disponível',
      'oculto': 'Em avaliação',
      'removido': 'Removido',
    }.entries) {
      expect(
        estadoAnuncio({'estado': 'Disponivel', 'estado_moderacao': e.key}),
        e.value,
      );
    }
    expect(
      estadoAnuncio({'estado': 'Indisponivel', 'estado_moderacao': 'ativo'}),
      'Indisponível',
    );
  });
  testWidgets('Ensaio cria, edita, cancela e confirma remoção', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final api = LojaLocal(AuthService('http://127.0.0.1/api'));
    final bytes = await t.runAsync(
      () async =>
          (await rootBundle.load('assets/images/loja_gato.png')).buffer
              .asUint8List(),
    );
    final upload = await api.imagem(bytes!, 'produto');
    await submeterAnuncio(
      api,
      peca: 1,
      upload: upload,
      titulo: 'Gato',
      descricao: '',
      materiais: 500,
      portes: 600,
      preco: 2000,
      email: 'teste@example.org',
    );
    expect(await pecasParaVenda(api), hasLength(1));
    await t.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: MeusAnuncios(api)),
    );
    await t.pumpAndSettle();
    expect(find.text('Em avaliação'), findsOneWidget);
    await t.tap(find.text('Editar'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).first, 'Gato branco');
    t.testTextInput.hide();
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView), const Offset(0, -900));
    await t.pumpAndSettle();
    await t.tap(find.text('Rever anúncio'));
    await t.pumpAndSettle();
    await t.tap(find.text('Simular envio'));
    await t.pumpAndSettle();
    expect(find.text('Gato branco'), findsOneWidget);
    for (final acao in ['Cancelar', 'Confirmar remoção']) {
      await t.tap(find.text('Remover'));
      await t.pumpAndSettle();
      await t.tap(find.text(acao));
      await t.pumpAndSettle();
    }
    expect(find.textContaining('Ainda não tens anúncios'), findsOneWidget);
    expect(await pecasParaVenda(api), hasLength(2));
  });
}
