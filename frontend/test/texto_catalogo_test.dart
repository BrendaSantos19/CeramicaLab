import 'package:flutter_test/flutter_test.dart';
import 'package:ceramica_lab/core/utils/texto_catalogo.dart';

void main() {
  test('Normaliza os nomes e mantém os acentos existentes', () {
    expect(textoCatalogo('Mini Dragao'), 'Mini Dragão');
    expect(textoCatalogo('Primeira Peca'), 'Primeira Peça');
    expect(
      textoCatalogo('Primeira submissao concluida'),
      'Primeira submissão concluída',
    );
    expect(textoCatalogo('Nível · Intermédio'), 'Nível · Intermédio');
    expect(fotoModelo('Mini Dragão'), fotoModelo('Mini Dragao'));
  });
}
