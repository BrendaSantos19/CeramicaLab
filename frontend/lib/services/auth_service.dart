import 'dart:convert';
import 'dart:io';

import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'dart:async';

import 'package:google_sign_in_android/google_sign_in_android.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart'
    as google_platform;

class AuthService {
  final String base;

  AuthService(this.base);

  static const google = String.fromEnvironment('GOOGLE_CLIENT_ID');
  static const microsoft = String.fromEnvironment('MICROSOFT_CLIENT_ID');
  static const tenant = String.fromEnvironment('MICROSOFT_TENANT_ID');
  static const store = FlutterSecureStorage();
  static Future<void>? initGoogle;

  String get chave => 'sessao.$base';
  Future<Map> api(
    String metodo, {
    String caminho = '/sessao',
    String? token,
    Map? body,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final uri = Uri.parse('$base$caminho');
      if (uri.scheme != 'https' &&
          !['10.0.2.2', '127.0.0.1', 'localhost'].contains(uri.host)) {
        throw StateError('HTTPS');
      }
      final req = await client.openUrl(metodo, uri);
      req.followRedirects = false;
      req.headers.set('Accept', 'application/json');
      if (token != null) req.headers.set('Authorization', 'Bearer $token');
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode(body));
      }
      final res = await req.close().timeout(const Duration(seconds: 25));
      final data = await utf8.decoder.bind(res).join();
      if (res.statusCode == 204) return {};
      if (res.statusCode == 401 && token != null) {
        await store.delete(key: chave);
        return {};
      }

      if (res.statusCode != 200) {
        throw AuthException(res.statusCode);
      }
      return jsonDecode(data) as Map;
    } finally {
      client.close(force: true);
    }
  }

  // Solicitar um novo Nonce ao Laravel
  Future<String> obterNonce() async {
    final resposta = await api('POST', caminho: '/sessao/nonce');

    final nonce = resposta['nonce'];

    if (nonce is! String || nonce.length != 64) {
      throw StateError('Nonce inválido');
    }

    return nonce;
  }

  // Restaurar sessão existente
  Future<String?> restaurar() async {
    final token = await store.read(key: chave);

    if (token == null || token.isEmpty) {
      return null;
    }

    final resposta = await api('GET', token: token);

    return resposta['nome'] as String?;
  }

  // Terminar sessão
  Future<void> sair() async {
    final token = await store.read(key: chave);

    if (token != null && token.isNotEmpty) {
      await api('DELETE', token: token);
    }

    await store.delete(key: chave);
  }

  // Autenticação Google
  Future<String> entrarGoogle() async {
    if (google.isEmpty) {
      throw StateError('config');
    }

    String? id;

    if (Platform.isAndroid || Platform.isIOS) {
      final nonce = await obterNonce();

      final plataforma = Platform.isAndroid
          ? GoogleSignInAndroid()
          : google_platform.GoogleSignInPlatform.instance;

      await plataforma.init(
        google_platform.InitParameters(serverClientId: google, nonce: nonce),
      );

      final resultado = await plataforma.authenticate(
        const google_platform.AuthenticateParameters(),
      );

      id = resultado.authenticationTokens.idToken;
    } else {
      final g = GoogleSignIn.instance;

      await (initGoogle ??= g.initialize(serverClientId: google));

      id = (await g.authenticate()).authentication.idToken;
    }

    return _criarSessao('google', id);
  }

  // Autenticação Microsoft
  Future<String> entrarMicrosoft() async {
    if (microsoft.isEmpty || tenant.isEmpty) {
      throw StateError('config');
    }

    final url = 'https://login.microsoftonline.com/$tenant/oauth2/v2.0';

    final resultado = await const FlutterAppAuth().authorizeAndExchangeCode(
      AuthorizationTokenRequest(
        microsoft,
        'pt.ceramicalab.login://callback',
        serviceConfiguration: AuthorizationServiceConfiguration(
          authorizationEndpoint: '$url/authorize',
          tokenEndpoint: '$url/token',
        ),
        scopes: ['openid', 'profile', 'email'],
        promptValues: ['select_account'],
      ),
    );

    return _criarSessao('microsoft', resultado.idToken);
  }

  // Enviar o token de identidade ao Laravel
  Future<String> _criarSessao(String provedor, String? idToken) async {
    if (idToken == null || idToken.isEmpty) {
      throw StateError('token');
    }

    final resposta = await api(
      'POST',
      body: {'provedor': provedor, 'id_token': idToken},
    );

    final token = resposta['token'];
    final nome = resposta['nome'];

    if (token is! String || token.isEmpty || nome is! String || nome.isEmpty) {
      throw StateError('resposta');
    }

    await store.write(key: chave, value: token);

    return nome;
  }
}

// Erros devolvidos pela API
class AuthException implements Exception {
  final int statusCode;

  final String? codigo;
  const AuthException(this.statusCode, {this.codigo});

  String get mensagem {
    switch (statusCode) {
      case 401:
        return 'Não foi possível validar a identidade. Tente novamente.';

      case 403:
        return 'Esta conta não tem acesso à aplicação.';

      case 409:
        return 'Este email já está associado a outro método de entrada.';

      case 422:
        return 'Os dados de autenticação são inválidos.';

      case 429:
        return 'Demasiadas tentativas. Aguarde um momento.';

      default:
        return 'Serviço temporariamente indisponível. Tente novamente.';
    }
  }
}
