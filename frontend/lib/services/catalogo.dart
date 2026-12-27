import 'dart:convert';
import 'dart:io';

typedef Dados = Map<String, dynamic>;

class Catalogo {
  final String base;
  const Catalogo([
    this.base = const String.fromEnvironment(
      'API_URL',
      defaultValue: 'http://10.0.2.2:8137/api',
    ),
  ]);

  Future<dynamic> _get(String caminho) async {
    final cliente = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8);
    try {
      final pedido = await cliente.getUrl(Uri.parse('$base/$caminho'));
      pedido.headers.set('Accept', 'application/json');
      final resposta = await pedido.close().timeout(
        const Duration(seconds: 45),
      );
      if (resposta.statusCode != 200) {
        throw HttpException('HTTP ${resposta.statusCode}');
      }
      return jsonDecode(
        await utf8.decoder
            .bind(resposta)
            .join()
            .timeout(const Duration(seconds: 15)),
      );
    } finally {
      cliente.close(force: true);
    }
  }

  Future<List<Dados>> modelos() async {
    final lista = <Dados>[];
    for (var pagina = 1; ; pagina++) {
      final dados = await _get('modelos?page=$pagina') as Dados;
      lista.addAll((dados['data'] as List).cast<Dados>());
      if (pagina >= (dados['last_page'] as int)) return lista;
    }
  }

  Future<List<Dados>> temas() async {
    final lista = await _get('temas') as List;
    return lista.cast<Dados>();
  }
}
