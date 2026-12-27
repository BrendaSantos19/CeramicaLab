import 'catalogo.dart';

import 'dart:io';
import 'dart:typed_data';

import 'auth_service.dart';
import 'inicio_service.dart';

class TemaPerfil {
  final int id;
  final String nome;
  const TemaPerfil(this.id, this.nome);
}

class MedalhaPerfil {
  final int id;
  final String nome;
  final int pontos;
  final bool desbloqueada;
  final DateTime? data;
  final String? descricao, criterio, icone;

  MedalhaPerfil._(Map m)
    : id = m['id'],
      nome = m['nome'],
      pontos = m['score_necessario'],
      desbloqueada = m['desbloqueada'],
      data = m['data_atribuicao'] == null
          ? null
          : DateTime.parse(m['data_atribuicao']),
      descricao = m['descricao'],
      criterio = m['criterio_desbloqueio'],
      icone = m['icone'];
}

class Perfil {
  final List<TemaPerfil> temas;
  final int id;
  final String nome;
  final NivelInicio nivel;
  final int pontos;
  final int totalMedalhas;
  final int? uploadId;
  static const imagemPadrao = 'assets/images/perfil_padrao.png';

  const Perfil({
    this.temas = const [],
    required this.id,
    required this.nome,
    required this.nivel,
    required this.pontos,
    required this.totalMedalhas,
    required this.uploadId,
  });
}

class PerfilService {
  final AuthService auth;
  const PerfilService(this.auth);
  Future<List<Dados>> temasDisponiveis() => Catalogo(auth.base).temas();

  Future<String> _token() async {
    final token = await AuthService.store.read(key: auth.chave);
    if (token == null || token.isEmpty) throw const AuthException(401);
    return token;
  }

  Future<Perfil> carregar() async {
    final token = await _token();
    Future<Map> obter(String caminho) async {
      final dados = await auth.api('GET', caminho: caminho, token: token);
      if (dados.isEmpty) throw const AuthException(401);
      return dados;
    }

    final id = (await obter('/sessao'))['id'];
    if (id is! int || id < 1) throw const FormatException('Sessão inválida');
    final perfil = await obter('/perfil/$id');
    if (perfil['id'] != id) throw const FormatException('Perfil inesperado');
    final nome = perfil['nome'];
    final nivel = perfil['nivel'];
    final pontos = perfil['pontuacao_total'];
    final upload = perfil['upload_id'];
    if (nome is! String ||
        nome.trim().isEmpty ||
        nivel is! Map ||
        nivel['nome'] is! String ||
        pontos is! int ||
        (upload != null && (upload is! int || upload < 1))) {
      throw const FormatException('Perfil incompleto');
    }
    final total = (await obter('/dashboard/$id'))['medalhas'];
    if (total is! int || total < 0) {
      throw const FormatException('Total de medalhas inválido');
    }
    final temas = perfil['temas'];
    if (temas is! List) throw const FormatException('Temas inválidos');
    return Perfil(
      temas: temas
          .map((t) {
            if (t is! Map || t['id'] is! int || t['nome'] is! String) {
              throw const FormatException('Tema inválido');
            }
            return TemaPerfil(t['id'], t['nome']);
          })
          .toList(growable: false),
      id: id,
      nome: nome.trim(),
      nivel: NivelInicio.ler(nivel['nome']),
      pontos: pontos,
      totalMedalhas: total,
      uploadId: upload as int?,
    );
  }

  Future<List<MedalhaPerfil>> medalhas() async {
    final resposta = await auth.api(
      'GET',
      caminho: '/medalhas',
      token: await _token(),
    );
    if (resposta.isEmpty) throw const AuthException(401);
    final lista = resposta['data'];
    if (lista is! List) {
      throw const FormatException('Lista de medalhas inválida');
    }
    return lista
        .map((m) {
          if (m is! Map ||
              m['id'] is! int ||
              m['nome'] is! String ||
              m['score_necessario'] is! int ||
              m['desbloqueada'] is! bool) {
            throw const FormatException('Medalha inválida');
          }
          return MedalhaPerfil._(m);
        })
        .toList(growable: false);
  }

  Future<void> atualizar(Perfil perfil, {String? nome, int? uploadId}) async {
    if ((nome == null && uploadId == null) ||
        (nome != null && nome.trim().isEmpty) ||
        (uploadId != null && uploadId < 1)) {
      throw ArgumentError('Dados do perfil inválidos');
    }
    final resposta = await auth.api(
      'PUT',
      caminho: '/perfil/${perfil.id}',
      token: await _token(),
      body: {if (nome != null) 'nome': nome.trim(), 'upload_id': ?uploadId},
    );
    if (resposta.isEmpty) throw const AuthException(401);
    final dados = resposta['data'];
    if (dados is! Map || dados['id'] != perfil.id) {
      throw const FormatException('Perfil inesperado');
    }
  }

  // A fotografia é privada. A rota pública de imagens não aceita perfis.
  Future<Uint8List?> fotografia(Perfil perfil) async {
    final id = perfil.uploadId;
    if (id == null) return null;
    final uri = Uri.parse('${auth.base}/uploads/$id');
    if (uri.scheme != 'https' &&
        !(uri.scheme == 'http' &&
            const ['localhost', '127.0.0.1', '10.0.2.2'].contains(uri.host))) {
      throw StateError('HTTPS');
    }
    final token = await _token();
    final cliente = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final pedido = await cliente.getUrl(uri);
      pedido.followRedirects = false;
      pedido.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      pedido.headers.set(HttpHeaders.acceptHeader, 'image/*');
      final resposta = await pedido.close().timeout(
        const Duration(seconds: 25),
      );
      if (resposta.statusCode == 404) return null;
      if (resposta.statusCode != 200) throw AuthException(resposta.statusCode);
      if (!const [
        'image/png',
        'image/jpeg',
        'image/webp',
      ].contains(resposta.headers.contentType?.mimeType)) {
        throw const FormatException('Formato de fotografia inválido');
      }
      final bytes = BytesBuilder(copy: false);
      await for (final parte in resposta.timeout(const Duration(seconds: 15))) {
        bytes.add(parte);
      }
      return bytes.takeBytes();
    } finally {
      cliente.close(force: true);
    }
  }

  Future<void> alterarTema(int id, int temaId, bool adicionar) async {
    final resposta = await auth.api(
      adicionar ? 'POST' : 'DELETE',
      caminho: '/utilizadores/$id/temas',
      token: await _token(),
      body: {'tema_id': temaId},
    );

    if (resposta.isEmpty) {
      throw const AuthException(401);
    }
  }
}
