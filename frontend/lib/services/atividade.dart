import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'auth_service.dart';
import 'catalogo.dart';

class Atividade {
  final AuthService auth;
  const Atividade(this.auth);
  Future<http.Response> enviar(http.BaseRequest pedido) async {
    final token = await AuthService.store.read(key: auth.chave);
    if (token == null || token.isEmpty) throw const AuthException(401);
    final uri = pedido.url;
    if (uri.scheme != 'https' &&
        !(uri.scheme == 'http' &&
            const ['10.0.2.2', '127.0.0.1', 'localhost'].contains(uri.host))) {
      throw StateError('HTTPS');
    }
    pedido.followRedirects = false;
    pedido.headers.addAll({
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    });
    final cliente = http.Client();
    try {
      final resposta = await cliente
          .send(pedido)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 45));
      if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
        String? codigo;
        if (uri.path.endsWith('/etapas/avaliar') ||
            uri.path.endsWith('/produtos/sugerir-preco')) {
          try {
            final erro = jsonDecode(utf8.decode(resposta.bodyBytes));
            if (erro is Map && erro['codigo'] is String) {
              codigo = erro['codigo'];
            }
          } on FormatException {
            // Uma resposta de rede sem JSON mantém o código HTTP.
          }
        }
        throw AuthException(resposta.statusCode, codigo: codigo);
      }
      return resposta;
    } finally {
      cliente.close();
    }
  }

  Future<dynamic> pedir(String rota, {Dados? dados, String? metodo}) async {
    final pedido = http.Request(
      metodo ?? (dados == null ? 'GET' : 'POST'),
      Uri.parse('${auth.base}$rota'),
    );
    if (dados != null) {
      pedido.headers['Content-Type'] = 'application/json; charset=utf-8';
      pedido.bodyBytes = utf8.encode(jsonEncode(dados));
    }
    final resposta = await enviar(pedido);
    return resposta.bodyBytes.isEmpty
        ? null
        : jsonDecode(utf8.decode(resposta.bodyBytes));
  }

  Future<int> imagem(Uint8List bytes, String tipo) async {
    if (bytes.isEmpty || bytes.length > 2097152) {
      throw const FormatException('Imagem inválida');
    }
    final pedido = http.MultipartRequest(
      'POST',
      Uri.parse('${auth.base}/uploads'),
    );
    pedido.fields['tipo_upload'] = tipo;
    pedido.files.add(
      http.MultipartFile.fromBytes('imagem', bytes, filename: 'peca.jpg'),
    );
    final resposta = await enviar(pedido);
    return jsonDecode(utf8.decode(resposta.bodyBytes))['data']['id'] as int;
  }

  Future<List<Dados>> pendentes(int conta) async {
    final lista = <int, Dados>{};
    final dados = (await pedir('/submissoes') as List).cast<Dados>();
    dados.sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));
    for (final s in dados) {
      if (s['utilizador_id'] != conta) continue;
      final id = s['modelo_id'] as int;
      final titulo = s['modelo']?['titulo'];
      if (s['estado_geral'] == 'Em Progresso' && titulo is String) {
        final percentagem = (s['percentagem_conclusao'] as num?) ?? 0;
        lista[id] = {
          'id': id,
          'titulo': titulo,
          'passo': percentagem >= 60
              ? 3
              : percentagem >= 30
              ? 2
              : 1,
        };
      }
    }

    return lista.values.toList();
  }

  static const tipos = ['Moldada', 'Seca_Lixada', 'Finalizada'];
  Future<List<Dados>> historico(int modelo) async {
    final lista = (await pedir('/submissoes') as List)
        .cast<Dados>()
        .where((s) => s['modelo_id'] == modelo)
        .toList();
    lista.sort((a, b) => (b['id'] as int).compareTo(a['id'] as int));
    return lista;
  }

  Future<Dados> abrir(int modelo) async {
    final resposta =
        await pedir('/submissoes', dados: {'modelo_id': modelo}) as Dados;
    final peca = resposta['data'] as Dados;
    if (peca['modelo_id'] != modelo ||
        peca['id'] is! int ||
        resposta['conversa_id'] is! int) {
      throw const FormatException();
    }
    return {
      ...peca,
      'conversa_id': resposta['conversa_id'],
      'repeticao': resposta['repeticao'] == true,
    };
  }

  Future<Dados> consultar(int modelo, int id) async {
    final peca = await pedir('/submissoes/$id') as Dados;
    if (peca['modelo_id'] != modelo ||
        peca['id'] != id ||
        peca['etapas'] is! List) {
      throw const FormatException();
    }
    final etapas = (peca['etapas'] as List).cast<Dados>();
    etapas.sort(
      (a, b) => tipos
          .indexOf(a['tipo_etapa'])
          .compareTo(tipos.indexOf(b['tipo_etapa'])),
    );
    if (etapas.length > tipos.length ||
        etapas.indexed.any((item) => item.$2['tipo_etapa'] != tipos[item.$1])) {
      throw const FormatException('Sequência de etapas inválida');
    }
    return peca;
  }

  Future<Dados> enviarEtapa(
    int id,
    int indice,
    int upload, {
    String? acabamento,
    int? adicional,
    String? avaliacaoId,
  }) async {
    return await pedir(
      avaliacaoId == null ? '/etapas/avaliar' : '/etapas',
      dados: {
        'submissao_id': id,
        'tipo_etapa': tipos[indice],
        if (indice == 2 && acabamento != null) 'acabamento': acabamento,
        'upload_id': upload,
        'upload_adicional_id': ?adicional,
        'avaliacao_id': ?avaliacaoId,
      },
    ) as Dados;
  }
}
