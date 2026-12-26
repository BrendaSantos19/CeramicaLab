import 'dart:io';

import 'package:ceramica_lab/services/catalogo.dart';

Future<void> main() async {
  final itens = await const Catalogo('http://127.0.0.1:8137/api').modelos();
  if (itens.isEmpty) throw StateError('Catálogo vazio');
  for (final m in itens) {
    stdout.writeln(
      "${m['titulo']} | ${m['tema']['nome']} | ${m['nivel']['nome']}",
    );
  }
}
