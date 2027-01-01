import 'dart:io';
import 'dart:ui' as ui;

import 'package:ceramica_lab/widgets/capa_modelo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Exportar as referências do catálogo', () async {
    final pasta = Directory(
      '../backend/ceramica-lab-api/resources/dados/referencias',
    );
    await pasta.create(recursive: true);
    for (final item in CapaModelo.zonas.entries) {
      final ficha = item.key.replaceFirst('missao_', 'ficha_');
      final bytes = await File('assets/images/$ficha.jpeg').readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final original = (await codec.getNextFrame()).image;
      final r = item.value;
      final origem = ui.Rect.fromLTRB(
        r.left * original.width / 690,
        r.top * original.height / 920,
        r.right * original.width / 690,
        r.bottom * original.height / 920,
      );
      final w = origem.width.round();
      final h = origem.height.round();
      final gravador = ui.PictureRecorder();
      ui.Canvas(gravador).drawImageRect(
        original,
        origem,
        ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
        ui.Paint()..filterQuality = ui.FilterQuality.high,
      );
      final desenho = gravador.endRecording();
      final capa = await desenho.toImage(w, h);
      final png = await capa.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) throw StateError('Falha ao exportar $ficha');
      final destino = File('${pasta.path}/${item.key}.png');
      await destino.writeAsBytes(
        png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
      );
      stdout.writeln('${item.key} → $w × $h');
      capa.dispose();
      desenho.dispose();
      original.dispose();
      codec.dispose();
    }
  });
}
