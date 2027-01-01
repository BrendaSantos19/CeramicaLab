import 'dart:convert';
import 'dart:io';

import 'package:ceramica_lab/screens/learning/guias.dart';

void main() {
  const modelos = {
    'missao_gato': 'Gatinho Sentado',
    'missao_rosa': 'Rosa Decorativa',
    'missao_raposa': 'Raposa Anime',
    'missao_dragao': 'Mini Dragão',
    'missao_coruja': 'Coruja Realista',
  };

  final dados = <String, dynamic>{};

  for (final entrada in Guia.todos.entries) {
    final identificador = entrada.key;
    final guia = entrada.value;
    final titulo = modelos[identificador];

    if (titulo == null) {
      throw StateError('Modelo sem título definido: $identificador');
    }

    dados[identificador] = {
      'titulo': titulo,
      'materiais': guia.materiais,
      'passos': guia.passos,
    };

    stdout.writeln('$titulo: ${guia.passos.length} passos');
  }

  final ficheiro = File(
    '../backend/ceramica-lab-api/resources/dados/guias.json',
  );

  ficheiro.parent.createSync(recursive: true);

  const encoder = JsonEncoder.withIndent('  ');

  ficheiro.writeAsStringSync(encoder.convert(dados), encoding: utf8);

  stdout.writeln('Guias exportados com sucesso.');
}
