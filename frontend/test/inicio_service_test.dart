import 'package:ceramica_lab/services/auth_service.dart';
import 'package:ceramica_lab/services/inicio_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class ApiInicio extends AuthService {
  ApiInicio() : super('http://127.0.0.1:8137/api');
  bool expirada = false;
  bool semPontos = false;
  final pedidos = <String>[];
  @override
  Future<Map> api(
    String metodo, {
    String caminho = '/sessao',
    String? token,
    Map? body,
  }) async {
    pedidos.add(caminho);
    expect(metodo, 'GET');
    if (caminho == '/modelos?nivel=2') {
      expect(token, isNull);
      return {
        'data': List.generate(
          5,
          (i) => {'titulo': 'Modelo $i', 'pontuacao_maxima': 30},
        ),
      };
    }
    expect(token, 'teste');
    if (caminho == '/sessao') return {'id': 17, 'nivel_id': 2};
    expect(caminho, '/dashboard/17');
    if (expirada) return {};
    return {
      'utilizador': 'Brenda',
      'nivel': 'Intermedio',
      if (!semPontos) 'pontuacao_total': 83,
    };
  }
}

void main() {
  late ApiInicio api;
  late InicioService servico;
  setUp(() {
    api = ApiInicio();
    servico = InicioService(api);
    FlutterSecureStorage.setMockInitialValues({api.chave: 'teste'});
  });
  test(
    'Lê o painel da conta autenticada e filtra três sugestões pelo nível',
    () async {
      final p = await servico.progresso();
      expect(p.nome, 'Brenda');
      expect(p.nivel, NivelInicio.intermedio);
      expect(p.pontos, 83);
      expect((await servico.missoes(p)).length, 3);
      expect(api.pedidos, ['/sessao', '/dashboard/17', '/modelos?nivel=2']);
    },
  );
  test('Recusa pedidos sem sessão', () async {
    FlutterSecureStorage.setMockInitialValues({});
    await expectLater(servico.progresso(), throwsA(isA<AuthException>()));
    expect(api.pedidos, isEmpty);
  });
  test('Deteta expiração ao carregar o painel', () async {
    api.expirada = true;
    await expectLater(
      servico.progresso(),
      throwsA(isA<AuthException>().having((e) => e.statusCode, 'estado', 401)),
    );
  });
  test('Não substitui pontos em falta por zero', () async {
    api.semPontos = true;
    await expectLater(servico.progresso(), throwsFormatException);
  });
  test('Reconhece os quatro níveis com e sem acentos', () {
    for (final n in NivelInicio.values) {
      expect(NivelInicio.ler(n.titulo), n);
      expect(NivelInicio.ler(n.ficheiro), n);
    }
  });
}
