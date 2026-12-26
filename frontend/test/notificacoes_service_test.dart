import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ceramica_lab/services/auth_service.dart';
import 'package:ceramica_lab/services/notificacoes_service.dart';

class _Api extends AuthService {
  _Api() : super('http://127.0.0.1:8137/api');
  final pedidos = <String>[];
  Map resposta = {};
  @override
  Future<Map> api(
    String metodo, {
    String caminho = '/sessao',
    String? token,
    Map? body,
  }) async {
    expect(token, 'simulado');
    expect(body, isNull);
    pedidos.add('$metodo $caminho');
    return resposta;
  }
}

void main() {
  late _Api api;
  late NotificacoesService servico;
  setUp(() {
    api = _Api();
    servico = NotificacoesService(api);
    FlutterSecureStorage.setMockInitialValues({api.chave: 'simulado'});
  });
  test('Conta apenas com a sessão guardada', () async {
    api.resposta = {'nao_lidas': 2};
    expect(await servico.naoLidas(), 2);
    expect(api.pedidos, ['GET /notificacoes/nao-lidas']);
  });
  test('Lê a página indicada sem marcar notificações', () async {
    api.resposta = {
      'data': [
        {
          'id': 7,
          'mensagem': 'Olá',
          'tipo': 'gosto',
          'lida': false,
          'data_criacao': '2026-12-26 20:00:00',
        },
      ],
      'last_page': 3,
      'current_page': 2,
    };
    final p = await servico.listar(pagina: 2);
    expect(p.itens.single.mensagem, 'Olá');
    expect(p.itens.single.lida, isFalse);
    expect(p.ultima, 3);
    expect(api.pedidos, ['GET /notificacoes?page=2']);
  });
  test('Confirma a leitura individual e em grupo', () async {
    api.resposta = {'id': 7, 'lida': true};
    await servico.ler(7);
    api.resposta = {'atualizadas': 0};
    await servico.lerTodas();
    expect(api.pedidos, [
      'PATCH /notificacoes/7/ler',
      'PATCH /notificacoes/ler-todas',
    ]);
  });
  test('Rejeita sessão expirada ou ausente', () async {
    final semSessao = throwsA(
      isA<AuthException>().having((e) => e.statusCode, 'estado', 401),
    );
    await expectLater(servico.listar(), semSessao);
    FlutterSecureStorage.setMockInitialValues({});
    await expectLater(servico.lerTodas(), semSessao);
    expect(api.pedidos.length, 1);
  });
  test('Rejeita contagens inválidas e leitura de id diferente', () async {
    api.resposta = {'nao_lidas': -1};
    await expectLater(servico.naoLidas(), throwsFormatException);
    api.resposta = {'id': 8, 'lida': true};
    await expectLater(servico.ler(7), throwsFormatException);
  });
}
