import 'auth_service.dart';
import 'catalogo.dart';

enum NivelInicio {
  iniciante('Iniciante', 'iniciante'),
  intermedio('Intermédio', 'intermedio'),
  avancado('Avançado', 'avancado'),
  especialista('Especialista', 'especialista');

  const NivelInicio(this.titulo, this.ficheiro);
  final String titulo;
  final String ficheiro;
  String get icone => 'assets/icons/$ficheiro.png';

  static NivelInicio ler(String valor) {
    final chave = valor
        .trim()
        .toLowerCase()
        .replaceAll('é', 'e')
        .replaceAll('ç', 'c');
    return values.firstWhere(
      (n) => n.ficheiro == chave,
      orElse: () => throw const FormatException('Nível desconhecido'),
    );
  }
}

class ProgressoInicio {
  final int? conta;
  final String nome;
  final int nivelId;
  final NivelInicio nivel;
  final int pontos;
  const ProgressoInicio({
    this.conta,
    required this.nome,
    required this.nivelId,
    required this.nivel,
    required this.pontos,
  });
}

class InicioService {
  final AuthService auth;
  const InicioService(this.auth);

  Future<ProgressoInicio> progresso() async {
    final token = await AuthService.store.read(key: auth.chave);
    if (token == null || token.isEmpty) throw const AuthException(401);
    // AuthService devolve um mapa vazio quando o Sanctum rejeita a sessão.
    Future<Map> consultar(String caminho) async {
      final dados = await auth.api('GET', caminho: caminho, token: token);
      if (dados.isEmpty) throw const AuthException(401);
      return dados;
    }

    final sessao = await consultar('/sessao');
    final id = sessao['id'];
    final nivelId = sessao['nivel_id'];
    if (id is! int || id < 1 || nivelId is! int || nivelId < 1) {
      throw const FormatException('Sessão incompleta');
    }
    final painel = await consultar('/dashboard/$id');
    final nome = painel['utilizador'];
    final pontos = painel['pontuacao_total'];
    final nivel = painel['nivel'];
    if (nome is! String || nivel is! String || pontos is! int) {
      throw const FormatException('Progresso incompleto');
    }
    return ProgressoInicio(
      conta: id,
      nome: nome,
      nivelId: nivelId,
      nivel: NivelInicio.ler(nivel),
      pontos: pontos,
    );
  }

  // O Laravel ordena por id e devolve dez modelos por página.
  // A primeira página basta para as três sugestões do nível atual.
  Future<List<Dados>> missoes(ProgressoInicio progresso) async {
    final resposta = await auth.api(
      'GET',
      caminho: '/modelos?nivel=${progresso.nivelId}',
    );
    final lista = resposta['data'];
    if (lista is! List) throw const FormatException('Catálogo inválido');
    return lista
        .where(
          (m) =>
              m['nivel']?['nome'] == null ||
              NivelInicio.ler(m['nivel']['nome']).index <=
                  progresso.nivel.index,
        )
        .take(3)
        .map((item) {
          if (item is! Dados ||
              item['titulo'] is! String ||
              item['pontuacao_maxima'] is! int) {
            throw const FormatException('Modelo incompleto');
          }
          return item;
        })
        .toList(growable: false);
  }
}
