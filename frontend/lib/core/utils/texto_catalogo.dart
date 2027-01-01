// Corrigir apenas termos conhecidos do catálogo, nunca nomes pessoais.
String textoCatalogo(String texto) {
  const termos = {
    'dragao': 'dragão',
    'peca': 'peça',
    'pecas': 'peças',
    'submissao': 'submissão',
    'submissoes': 'submissões',
    'concluida': 'concluída',
    'concluidas': 'concluídas',
    'ceramica': 'cerâmica',
    'intermedio': 'intermédio',
    'avancado': 'avançado',
    'pontuacao': 'pontuação',
    'nivel': 'nível',
    'missao': 'missão',
    'missoes': 'missões',
    'avaliacao': 'avaliação',
    'decoracao': 'decoração',
    'instrucoes': 'instruções',
    'audio': 'áudio',
  };
  return texto.replaceAllMapped(RegExp(r'[A-Za-zÀ-ÖØ-öø-ÿ]+'), (m) {
    final palavra = m[0]!;
    final nova = termos[palavra.toLowerCase()];
    if (nova == null) return palavra;
    if (palavra == palavra.toUpperCase()) return nova.toUpperCase();
    return palavra[0] == palavra[0].toUpperCase()
        ? nova[0].toUpperCase() + nova.substring(1)
        : nova;
  });
}

String? fotoModelo(String titulo) => const {
  'gatinho sentado': 'missao_gato',
  'prato floral': 'missao_prato',
  'cogumelos da floresta': 'missao_cogumelos',
  'rosa decorativa': 'missao_rosa',
  'raposa anime': 'missao_raposa',
  'mini dragão': 'missao_dragao',
  'coruja realista': 'missao_coruja',
}[textoCatalogo(titulo).trim().toLowerCase()];
