import 'dart:convert';
import 'dart:io';

import 'package:ceramica_lab/services/atividade.dart';
import 'package:ceramica_lab/services/auth_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class TransporteLocal extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Sem sessão não envia nada e recusa HTTP externo', () async {
    final auth = AuthService('http://example.invalid/api');
    FlutterSecureStorage.setMockInitialValues({});
    await expectLater(
      Atividade(auth).historico(1),
      throwsA(isA<AuthException>()),
    );
    FlutterSecureStorage.setMockInitialValues({auth.chave: 'teste'});
    await expectLater(Atividade(auth).historico(1), throwsStateError);
  });
  test('Transporte local aceita listas, JSON UTF-8 e multipart sem seguir redirecionamentos', () async {
    final anterior = HttpOverrides.current;
    HttpOverrides.global = TransporteLocal();
    addTearDown(() {
      HttpOverrides.global = anterior;
    });
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final auth = AuthService('http://127.0.0.1:${server.port}/api');
    FlutterSecureStorage.setMockInitialValues({auth.chave: 'apenas-local'});
    final api = Atividade(auth);
    final rotas = <String>[];
    server.listen((req) async {
      final resposta = req.response;
      rotas.add(req.uri.path);
      final corpo = await utf8.decoder.bind(req).join();
      final autorizado =
          req.headers.value('authorization') == 'Bearer apenas-local';
      resposta.headers.contentType = ContentType.json;
      if (!autorizado) {
        resposta.statusCode = 401;
      } else if (req.uri.path == '/api/uploads') {
        final ok =
            req.headers.contentType?.mimeType == 'multipart/form-data' &&
            corpo.contains('name="tipo_upload"') &&
            corpo.contains('publicacao') &&
            corpo.contains('name="imagem"');
        resposta.statusCode = ok ? 201 : 422;
        resposta.write('{"data":{"id":42}}');
      } else if (req.uri.path == '/api/posts') {
        resposta.statusCode = 201;
        resposta.write(corpo);
      } else if (req.uri.path == '/api/submissoes') {
        resposta.write('[{"id":7,"modelo_id":5},{"id":9,"modelo_id":2}]');
      } else {
        resposta.statusCode = 302;
        resposta.headers.set('location', '/api/posts');
      }
      await resposta.close();
    });
    expect((await api.historico(5)).single['id'], 7);
    final id = await api.imagem(utf8.encode('teste'), 'publicacao');
    expect(id, 42);
    final resposta = await api.pedir(
      '/posts',
      dados: {'legenda': 'Peça de cerâmica', 'upload_id': id},
    );
    expect(resposta['legenda'], 'Peça de cerâmica');
    await expectLater(
      api.pedir('/redirecionar'),
      throwsA(isA<AuthException>().having((e) => e.statusCode, 'HTTP', 302)),
    );
    expect(rotas, [
      '/api/submissoes',
      '/api/uploads',
      '/api/posts',
      '/api/redirecionar',
    ]);
  }, timeout: const Timeout(Duration(seconds: 15)));
}
