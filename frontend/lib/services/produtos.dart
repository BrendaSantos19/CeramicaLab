import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'catalogo.dart';
import 'atividade.dart';

class PecaLoja {
  const PecaLoja(
    this.titulo,
    this.descricao,
    this.preco,
    this.imagem, {
    this.id,
    this.quantidade = 1,
    this.local,
    this.email = false,
    this.vendedor = "Artista de demonstração",
  });
  final Uint8List? local;
  final int quantidade;
  final bool email;
  final int? id;
  final String vendedor;
  final String titulo, descricao, preco;
  final Uri? imagem;

  factory PecaLoja.ler(Map dados, String base) {
    final titulo = dados['titulo'];
    final valor = dados['preco_final'].toString().replaceFirst(',', '.');
    final partes = valor.split('.');
    if (titulo is! String ||
        titulo.trim().isEmpty ||
        !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(valor)) {
      throw const FormatException('Produto inválido');
    }
    final centimos = partes.length == 1 ? '00' : partes.last.padRight(2, '0');
    final preco = centimos == '00' ? partes.first : '${partes.first},$centimos';
    final id = int.tryParse(dados['upload_id'].toString());
    return PecaLoja(
      titulo.trim(),
      (dados['descricao'] as String?)?.trim() ?? '',
      '$preco €',
      id == null || id <= 0 ? null : Uri.parse('$base/imagens/$id'),
      id: int.tryParse(dados['id'].toString()),
      quantidade: dados['quantidade'] ?? 1,
      email: dados['canal'] == 'email',
      vendedor: dados['vendedor']?['nome'] ?? 'Artista da comunidade',
    );
  }
}

Future<List<PecaLoja>> consultarLoja(Atividade api) async {
  if (api is LojaLocal) {
    return [
      for (final a in api.anuncios.values)
        if (a['estado_moderacao'] == 'ativo' && a['estado'] == 'Disponivel')
          PecaLoja(
            a['titulo'],
            a['descricao'] ?? '',
            euros(centimos(a['preco_final'], preco: true)!),
            null,
            local: api.fotos[a['upload_id']],
            quantidade: a['quantidade'],
            vendedor: 'Tu · ensaio',
          ),
      PecaLoja(
        'Vaso orgânico',
        'Vaso em tons naturais, modelado à mão.',
        '20 €',
        Uri.parse('asset:assets/images/loja_vaso.png'),
      ),
      PecaLoja(
        'Prato floral',
        'Pintura manual',
        '10 €',
        Uri.parse('asset:assets/images/loja_prato.png'),
      ),
      PecaLoja(
        'Gatinho',
        'Edição artesanal',
        '6 €',
        Uri.parse('asset:assets/images/loja_gato.png'),
      ),
    ];
  }
  final produtos = await api.pedir('/produtos') as List;
  return produtos
      .cast<Map>()
      .where(
        (p) => p['estado'] == 'Disponivel' && p['estado_moderacao'] == 'ativo',
      )
      .map((p) => PecaLoja.ler(p, api.auth.base))
      .toList();
}

typedef OpcaoVenda = ({int id, String titulo});
Future<List<OpcaoVenda>> pecasParaVenda(Atividade api) async {
  final lista = await api.pedir('/pecas-para-venda') as List;
  return [
    for (final p in lista) (id: p['id'] as int, titulo: p['titulo'] as String),
  ];
}

int? centimos(String valor, {bool preco = false}) {
  final texto = valor.trim().replaceAll(',', '.');
  if (preco
      ? !RegExp(r'^\d{1,8}(\.\d{1,2})?$').hasMatch(texto)
      : !RegExp(r'^\d{1,7}(\.\d{1,2})?$').hasMatch(texto)) {
    return null;
  }
  final partes = texto.split('.');
  return int.parse(partes.first) * 100 +
      (partes.length == 1 ? 0 : int.parse(partes.last.padRight(2, '0')));
}

String euros(int n) => '${n ~/ 100},${(n % 100).toString().padLeft(2, '0')} €';

typedef Sugestao = ({int preco, String motivo, bool simulada});
typedef Sugerir = Future<Sugestao> Function(int id, int materiais, int portes);

Future<Sugestao> pedirPreco(
  Atividade api,
  int id,
  int materiais,
  int portes,
) async {
  final resposta = await api.pedir(
    '/produtos/sugerir-preco',
    dados: {
      'submissao_id': id,
      'custo_materiais': (materiais / 100).toStringAsFixed(2),
      'custo_envio': (portes / 100).toStringAsFixed(2),
    },
  );
  final data = resposta['data'];
  final valor = centimos(data['preco_sugerido'].toString(), preco: true);
  final motivo = data['justificacao'];
  if (valor == null ||
      valor <= 0 ||
      valor < materiais + portes ||
      motivo is! String ||
      motivo.trim().isEmpty ||
      centimos(data['custo_total'].toString(), preco: true) !=
          materiais + portes) {
    throw const FormatException('Sugestão inválida');
  }
  return (preco: valor, motivo: motivo.trim(), simulada: false);
}

Future<void> submeterAnuncio(
  Atividade api, {
  int? editar,
  String? whatsapp,
  String? email,
  int quantidade = 1,
  int? anterior,
  required int peca,
  required int upload,
  required String titulo,
  required String descricao,
  required int materiais,
  required int portes,
  required int preco,
}) async {
  final resposta = await api.pedir(
    editar == null ? '/produtos' : '/produtos/$editar',
    metodo: editar == null ? null : 'PUT',
    dados: {
      'submissao_id': peca,
      'upload_id': upload,
      'quantidade': quantidade,
      'anterior': ?anterior,
      'whatsapp': ?whatsapp,
      'email_contacto': ?email,
      'titulo': titulo.trim(),
      if (editar != null || descricao.trim().isNotEmpty)
        'descricao': descricao.trim(),
      'custo_materiais': (materiais / 100).toStringAsFixed(2),
      'custo_envio': (portes / 100).toStringAsFixed(2),
      'preco_final': (preco / 100).toStringAsFixed(2),
    },
  );
  if (resposta['data']['estado_moderacao'] != 'oculto') {
    throw const FormatException('Estado de revisão inesperado');
  }
}

int numeroId(dynamic v) => int.parse(v.toString());

Future<Uint8List> fotoAnuncio(Atividade api, int id) async {
  if (api is LojaLocal) return api.fotos[id]!;
  return (await api.enviar(
    http.Request('GET', Uri.parse('${api.auth.base}/uploads/$id')),
  )).bodyBytes;
}

/// Sessão de ensaio sem pedidos HTTP, limitada à Loja.
class LojaLocal extends Atividade {
  LojaLocal(super.auth);
  final fotos = <int, Uint8List>{};
  final anuncios = <int, Dados>{};
  int ultimo = 0;
  @override
  Future<http.Response> enviar(http.BaseRequest pedido) =>
      throw UnsupportedError('Ensaio local');
  @override
  Future<int> imagem(Uint8List bytes, String tipo) async {
    fotos[++ultimo] = bytes;
    return ultimo;
  }

  @override
  Future<dynamic> pedir(String rota, {Dados? dados, String? metodo}) async {
    if (rota == '/pecas-para-venda') {
      return [
        for (final p in [
          {'id': 1, 'titulo': 'Gatinho Sentado'},
          {'id': 2, 'titulo': 'Rosa Decorativa'},
        ])
          if (!anuncios.values.any(
            (a) => a['submissao_id'] == p['id'] && a['quantidade'] != 0,
          ))
            p,
      ];
    }
    if (rota == '/meus-anuncios') {
      return anuncios.values.toList().reversed.toList();
    }
    if (rota == '/produtos' && dados == null) return [];
    if (rota.endsWith('/vendas') || rota.endsWith('/aprovar')) {
      final a = anuncios[int.parse(rota.split('/')[2])]!;
      if (rota.endsWith('/aprovar')) {
        a['estado_moderacao'] = 'ativo';
        return a;
      }
      final n = dados!['quantidade'] as int;
      if (a['estado_moderacao'] != 'ativo' ||
          n < 1 ||
          n > a['quantidade'] ||
          dados['anterior'] != a['quantidade']) {
        throw StateError('Quantidade inválida');
      }
      a['quantidade'] -= n;
      a['vendidas'] = (a['vendidas'] ?? 0) + n;
      if (a['quantidade'] == 0) a['estado'] = 'Indisponivel';
      return a;
    }
    final id = rota == '/produtos' ? ++ultimo : int.parse(rota.split('/').last);
    if (metodo == 'DELETE') {
      anuncios.remove(id);
      return null;
    }
    final a = <String, dynamic>{
      ...dados!,
      'vendidas': anuncios[id]?['vendidas'] ?? 0,
      'id': id,
      'estado': 'Disponivel',
      'estado_moderacao': 'oculto',
    };
    anuncios[id] = a;
    return {'data': a};
  }
}

bool emailValido(String s) =>
    s.length <= 254 &&
    s.split('@').first.length <= 64 &&
    !s.startsWith('.') &&
    !s.contains('..') &&
    !s.contains('.@') &&
    RegExp(
      r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:[.][A-Za-z0-9-]+)*[.][A-Za-z]{2,}$',
    ).hasMatch(s);
Uri linkEmail(String email, String mensagem) {
  if (!emailValido(email)) throw const FormatException('Email inválido');
  return Uri.parse(
    'mailto:$email?subject=Comunica%C3%A7%C3%A3o%20Cer%C3%A2mica%20Lab&body=${Uri.encodeComponent(mensagem)}',
  );
}

bool numeroValido(String numero) => numero.startsWith('+351')
    ? RegExp(r'^[+]351[0-9]{9}$').hasMatch(numero)
    : RegExp(r'^\+[1-9][0-9]{7,14}$').hasMatch(numero);
Uri linkWhatsApp(String numero, String mensagem) {
  if (!numeroValido(numero)) throw const FormatException('Número inválido');
  return Uri.parse(
    'https://wa.me/${numero.substring(1)}?text=${Uri.encodeComponent(mensagem)}',
  );
}
