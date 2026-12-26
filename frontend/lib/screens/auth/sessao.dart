import 'dart:convert';
import 'dart:io';

import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import 'package:google_sign_in_android/google_sign_in_android.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart'
    as google_platform;

class Sessao extends StatefulWidget {
  final String base;
  const Sessao(this.base, {super.key});
  @override
  State<Sessao> createState() => _SessaoState();
}

class _SessaoState extends State<Sessao> {
  static const google = String.fromEnvironment('GOOGLE_CLIENT_ID');
  static const microsoft = String.fromEnvironment('MICROSOFT_CLIENT_ID');
  static const tenant = String.fromEnvironment('MICROSOFT_TENANT_ID');
  static const store = FlutterSecureStorage();
  static Future<void>? initGoogle;
  String? nome;
  bool ocupado = false;

  String get chave => 'sessao.${widget.base}';
  Future<Map> api(
    String metodo, {
    String caminho = '/sessao',
    String? token,
    Map? body,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final uri = Uri.parse('${widget.base}$caminho');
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
        debugPrint('Erro HTTP: ${res.statusCode}');

        throw HttpException('Erro de autenticação: ${res.statusCode}');
      }
      return jsonDecode(data) as Map;
    } finally {
      client.close(force: true);
    }
  }

  @override
  void initState() {
    super.initState();
    executar('restaurar');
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

  Future<void> executar(String acao) async {
    if (ocupado) return;
    setState(() => ocupado = true);
    try {
      if (acao == 'restaurar' || acao == 'sair') {
        final t = await store.read(key: chave);
        if (acao == 'sair') {
          if (t != null) await api('DELETE', token: t);
          await store.delete(key: chave);
          nome = null;
        } else if (t != null) {
          nome = (await api('GET', token: t))['nome'];
        }
        return;
      }
      String? id;
      if (acao == 'google') {
        if (google.isEmpty) throw StateError('config');

        if (Platform.isAndroid) {
          // Gerar um valor diferente para cada tentativa
          final nonce = await obterNonce();

          // Criar uma instância de autenticação Android
          final googleAndroid = GoogleSignInAndroid();

          // Configurar o cliente e o nonce
          await googleAndroid.init(
            google_platform.InitParameters(
              serverClientId: google,
              nonce: nonce,
            ),
          );

          // Solicitar a autenticação
          final resultado = await googleAndroid.authenticate(
            const google_platform.AuthenticateParameters(),
          );

          // Obter o token de identidade
          id = resultado.authenticationTokens.idToken;
        } else {
          // Manter a implementação para outras plataformas
          final g = GoogleSignIn.instance;

          await (initGoogle ??= g.initialize(serverClientId: google));

          id = (await g.authenticate()).authentication.idToken;
        }
      } else {
        if (microsoft.isEmpty || tenant.isEmpty) throw StateError('config');
        final url = 'https://login.microsoftonline.com/$tenant/oauth2/v2.0';
        final result = await const FlutterAppAuth().authorizeAndExchangeCode(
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
        id = result.idToken;
      }
      if (id == null) throw StateError('token');
      final r = await api('POST', body: {'provedor': acao, 'id_token': id});
      await store.write(key: chave, value: r['token']);
      nome = r['nome'];
    } catch (e) {
      debugPrint('Ação: $acao');
      debugPrint('Tipo de erro: ${e.runtimeType}');

      if (e is GoogleSignInException) {
        debugPrint('Erro Google: ${e.code}');
      }
      if (mounted && acao != 'restaurar') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is StateError && e.message == 'config'
                  ? 'Fornecedor por configurar.'
                  : 'Operação não concluída. Tente novamente.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    enabled: !ocupado,
    onSelected: executar,
    itemBuilder: (_) => nome == null
        ? const [
            PopupMenuItem(value: 'google', child: Text('Entrar com Google')),
            PopupMenuItem(
              value: 'microsoft',
              child: Text('Entrar com Microsoft'),
            ),
          ]
        : const [PopupMenuItem(value: 'sair', child: Text('Terminar sessão'))],
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Text(
        ocupado ? 'Aguarde…' : nome ?? 'Entrar',
        overflow: TextOverflow.ellipsis,
      ),
    ),
  );
}
