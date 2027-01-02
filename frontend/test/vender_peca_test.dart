import 'dart:typed_data';

import 'package:ceramica_lab/services/auth_service.dart';
import 'package:ceramica_lab/services/atividade.dart';
import 'package:ceramica_lab/services/catalogo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:ceramica_lab/core/theme/app_theme.dart';
import 'package:ceramica_lab/screens/vender_peca.dart';
import 'package:ceramica_lab/services/produtos.dart';

class _ApiPreco extends Atividade {
  _ApiPreco() : super(AuthService('http://127.0.0.1/api'));
  @override
  Future<dynamic> pedir(String rota, {Dados? dados, String? metodo}) async {
    expect(rota, '/produtos/sugerir-preco');
    expect(dados, {
      'submissao_id': 1,
      'custo_materiais': '5.20',
      'custo_envio': '3.50',
    });
    return {
      'data': {
        'preco_sugerido': 18,
        'custo_total': 8.7,
        'justificacao': 'Detalhes da peça.',
      },
    };
  }
}

class _Envio extends _ApiPreco {
  int fotos = 0, pedidos = 0;
  @override
  Future<int> imagem(Uint8List bytes, String tipo) async {
    expect(tipo, 'produto');
    fotos++;
    return 13;
  }

  @override
  Future<dynamic> pedir(String rota, {Dados? dados, String? metodo}) async {
    expect(rota, '/produtos');
    expect(dados, {
      'submissao_id': 1,
      'upload_id': 13,
      'titulo': 'Gatinho',
      'custo_envio': '3.50',
      'custo_materiais': '5.20',
      'preco_final': '19.25',
      'quantidade': 1,
      'email_contacto': 'teste@example.org',
    });
    pedidos++;
    if (pedidos == 1) throw const AuthException(503);
    return {
      'data': {'estado_moderacao': 'oculto'},
    };
  }
}

void main() {
  test('Recusa confirmação sem revisão', () async {
    await expectLater(
      submeterAnuncio(
        _SemRevisao(),
        peca: 1,
        upload: 13,
        titulo: 'Gatinho',
        descricao: '',
        materiais: 520,
        portes: 350,
        preco: 1925,
      ),
      throwsFormatException,
    );
  });
  test('Envia apenas a submissão e os custos em euros', () async {
    final r = await pedirPreco(_ApiPreco(), 1, 520, 350);
    expect(r.preco, 1800);
    expect(r.simulada, isFalse);
  });
  testWidgets('IA desativada permite preço manual e alerta abaixo do custo', (
    t,
  ) async {
    t.view.physicalSize = const Size(686, 2000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        home: VenderPeca(
          carregar: () async => [(id: 1, titulo: 'Gato')],
          sugerir: (_, _, _) async =>
              throw const AuthException(503, codigo: 'ia_desativada'),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byType(DropdownButtonFormField<OpcaoVenda>));
    await t.pumpAndSettle();
    await t.tap(find.text('Gato · #1').last);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).at(2), '5');
    await t.enterText(find.byType(TextFormField).at(3), '3');
    await t.tap(find.text('Sugerir preço com IA'));
    await t.pumpAndSettle();
    expect(find.textContaining('desativada'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).last, '7');
    await t.pumpAndSettle();
    expect(find.textContaining('não cobre'), findsOneWidget);
  });
  test('Valores monetários com vírgula ou ponto, sem arredondar frações de cêntimo', () {
    expect(centimos('5,2'), 520);
    expect(centimos('0'), 0);
    expect(euros(centimos('5.20')! + centimos('3,50')!), '8,70 €');
    for (final texto in ['', '-1', '1.001', '1e3', '1,2.3']) {
      expect(centimos(texto), isNull);
    }
  });
  testWidgets('Falha e lista vazia não permitem anunciar', (t) async {
    var tentativas = 0;
    await t.pumpWidget(
      MaterialApp(
        home: VenderPeca(
          carregar: () async {
            if (tentativas++ == 0) throw const FormatException();
            return [];
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Tentar novamente'));
    await t.pumpAndSettle();
    expect(find.textContaining('Ainda não tens peças'), findsOneWidget);
    expect(find.text('Rever anúncio'), findsNothing);
  });
  testWidgets('Revê custo e fotografia e mantém os dados ao editar', (t) async {
    t.view.physicalSize = const Size(686, 2000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final envio = _Envio();
    final foto = await t.runAsync(
      () async =>
          (await rootBundle.load('assets/images/loja_gato.png')).buffer
              .asUint8List(),
    );
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: VenderPeca(
          carregar: () async => [(id: 1, titulo: 'Gatinho')],
          api: envio,
          escolher: () async => foto,
          sugerir: (_, _, _) async =>
              (preco: 1800, motivo: 'Exemplo', simulada: true),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Rever anúncio'));
    await t.pumpAndSettle();
    expect(find.text('Adiciona uma fotografia da peça.'), findsOneWidget);
    await t.tap(find.byType(DropdownButtonFormField<OpcaoVenda>));
    await t.pumpAndSettle();
    await t.tap(find.text('Gatinho · #1').last);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).at(1), 'Peça artesanal');
    await t.enterText(find.byType(TextFormField).at(2), '5,20');
    await t.enterText(find.byType(TextFormField).at(3), '3.50');
    await t.tap(find.text('Sugerir preço com IA'));
    await t.pumpAndSettle();
    await t.tap(find.text('Aceitar sugestão'));
    await t.pumpAndSettle();
    expect(find.text('18,00'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).at(2), '6');
    await t.pumpAndSettle();
    expect(find.text('18,00'), findsNothing);
    expect(find.text('Sugestão simulada'), findsNothing);
    await t.enterText(find.byType(TextFormField).at(2), '5,20');
    await t.enterText(find.byType(TextFormField).at(4), 'teste@example.org');
    await t.enterText(find.byType(TextFormField).last, '19,25');
    await t.runAsync(() async {
      await t.tap(find.text('Adicionar fotografia'));
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Rever anúncio'));
    await t.tap(find.text('Rever anúncio'));
    await t.pumpAndSettle();
    expect(find.text('Total de custos · 8,70 €'), findsOneWidget);
    expect(find.text('Preço final · 19,25 €'), findsOneWidget);
    await t.tap(find.text('Voltar a editar'));
    await t.pumpAndSettle();
    expect(find.text('Peça artesanal'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).at(1), '');
    await t.ensureVisible(find.text('Rever anúncio'));
    await t.tap(find.text('Rever anúncio'));
    await t.pumpAndSettle();
    expect(find.text('Total de custos · 8,70 €'), findsOneWidget);
    expect(find.text('Preço final · 19,25 €'), findsOneWidget);
    expect(find.text('Peça artesanal'), findsNothing);
    expect(envio.fotos, 0);
    await t.tap(find.text('Enviar para avaliação'));
    await t.pumpAndSettle();
    expect(find.textContaining('Verifica a ligação'), findsOneWidget);
    await t.tap(find.text('Enviar para avaliação'));
    await t.pumpAndSettle();
    expect(envio.pedidos, 2);
    expect(envio.fotos, 1);
    expect(find.text('Enviar para avaliação'), findsNothing);
  });
}

class _SemRevisao extends _ApiPreco {
  @override
  Future<dynamic> pedir(String rota, {Dados? dados, String? metodo}) async => {
    'data': {'estado_moderacao': 'ativo'},
  };
}
