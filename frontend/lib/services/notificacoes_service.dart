import 'auth_service.dart';

class Notificacao {
  final int id;
  final String mensagem;
  final String tipo;
  final bool lida;
  final DateTime data;
  const Notificacao({
    required this.id,
    required this.mensagem,
    required this.tipo,
    required this.lida,
    required this.data,
  });

  factory Notificacao.deJson(Object? json) {
    if (json case {
      'id': int id,
      'mensagem': String mensagem,
      'tipo': String tipo,
      'lida': bool lida,
      'data_criacao': String data,
    }) {
      return Notificacao(
        id: id,
        mensagem: mensagem,
        tipo: tipo,
        lida: lida,
        data: DateTime.parse(data).toLocal(),
      );
    }
    throw const FormatException('Notificação inválida');
  }
}

typedef PaginaNotificacoes = ({
  List<Notificacao> itens,
  int pagina,
  int ultima,
});

class NotificacoesService {
  final AuthService auth;
  const NotificacoesService(this.auth);

  Future<Map> _pedido(String metodo, String sufixo) async {
    final token = await AuthService.store.read(key: auth.chave);
    if (token == null || token.isEmpty) throw const AuthException(401);
    final resposta = await auth.api(
      metodo,
      caminho: '/notificacoes$sufixo',
      token: token,
    );
    if (resposta.isEmpty) throw const AuthException(401);
    return resposta;
  }

  Future<int> naoLidas() async {
    final resposta = await _pedido('GET', '/nao-lidas');
    final n = resposta['nao_lidas'];
    if (n is! int || n < 0) throw const FormatException('Contagem inválida');
    return n;
  }

  Future<PaginaNotificacoes> listar({int pagina = 1}) async {
    if (pagina < 1) throw ArgumentError.value(pagina, 'pagina');
    final resposta = await _pedido('GET', '?page=$pagina');
    final ultima = resposta['last_page'];
    final dados = resposta['data'];
    if (dados is! List ||
        ultima is! int ||
        ultima < 1 ||
        resposta['current_page'] != pagina) {
      throw const FormatException('Página inválida');
    }
    return (
      itens: dados.map(Notificacao.deJson).toList(growable: false),
      pagina: pagina,
      ultima: ultima,
    );
  }

  Future<void> ler(int id) async {
    if (id < 1) throw ArgumentError.value(id, 'id');
    final resposta = await _pedido('PATCH', '/$id/ler');
    if (resposta['id'] != id || resposta['lida'] != true) {
      throw const FormatException('Leitura não confirmada');
    }
  }

  Future<void> lerTodas() async {
    final resposta = await _pedido('PATCH', '/ler-todas');
    final total = resposta['atualizadas'];
    if (total is! int || total < 0) {
      throw const FormatException('Leitura não confirmada');
    }
  }
}
