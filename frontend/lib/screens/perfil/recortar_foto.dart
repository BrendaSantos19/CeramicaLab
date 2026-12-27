import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

class RecortarFoto extends StatefulWidget {
  const RecortarFoto({super.key, required this.imagem});
  final ui.Image imagem;
  @override
  State<RecortarFoto> createState() => _RecortarFotoState();
}

class _RecortarFotoState extends State<RecortarFoto> {
  double zoom = 1, inicial = 1;
  late Offset centro = Offset(
    widget.imagem.width / 2,
    widget.imagem.height / 2,
  );
  Offset ancora = Offset.zero;
  bool ocupado = false;
  String? erro;
  double get lado => math.min(widget.imagem.width, widget.imagem.height) / zoom;
  Rect get origem => Rect.fromCenter(center: centro, width: lado, height: lado);
  void ajustar(double valor, Offset ponto, Offset relativo) {
    setState(() {
      zoom = valor.clamp(1.0, 5.0);
      final pos = ponto - relativo * lado;
      final r = lado / 2;
      centro = Offset(
        pos.dx.clamp(r, widget.imagem.width - r),
        pos.dy.clamp(r, widget.imagem.height - r),
      );
    });
  }

  Future<void> confirmar() async {
    setState(() => ocupado = true);
    try {
      final gravador = ui.PictureRecorder();
      final tela = ui.Canvas(gravador);
      _Foto(widget.imagem, origem).paint(tela, const Size.square(512));
      final desenho = gravador.endRecording();
      final imagem = await desenho.toImage(512, 512);
      desenho.dispose();
      final dados = await imagem.toByteData(format: ui.ImageByteFormat.png);
      imagem.dispose();
      if (dados == null || dados.lengthInBytes > 2097152) {
        throw const FormatException();
      }
      if (mounted) {
        Navigator.pop(
          context,
          dados.buffer.asUint8List(dados.offsetInBytes, dados.lengthInBytes),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          ocupado = false;
          erro = 'Não foi possível recortar a imagem.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.surface,
    appBar: AppBar(title: const Text('Ajustar fotografia')),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, c) {
          final d = math.min(
            420.0,
            math.min(c.maxWidth - 36, math.max(180.0, c.maxHeight - 190)),
          );
          Offset relativo(Offset p) => p / d - const Offset(.5, .5);
          return SingleChildScrollView(
            child: Center(
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  GestureDetector(
                    onScaleStart: (e) {
                      inicial = zoom;
                      ancora = centro + relativo(e.localFocalPoint) * lado;
                    },
                    onScaleUpdate: (e) => ajustar(
                      inicial * e.scale,
                      ancora,
                      relativo(e.localFocalPoint),
                    ),
                    child: ClipOval(
                      child: CustomPaint(
                        size: Size.square(d),
                        painter: _Foto(widget.imagem, origem),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Arrasta a fotografia e ajusta o zoom.',
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(
                    width: d,
                    child: Slider(
                      min: 1,
                      max: 5,
                      value: zoom,
                      onChanged: (v) => ajustar(v, centro, Offset.zero),
                    ),
                  ),
                  if (erro != null) Text(erro!),
                  Wrap(
                    spacing: 16,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancelar'),
                      ),
                      FilledButton(
                        onPressed: ocupado ? null : confirmar,
                        child: const Text('Usar fotografia'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _Foto extends CustomPainter {
  final ui.Image imagem;
  final Rect origem;
  const _Foto(this.imagem, this.origem);
  @override
  void paint(Canvas canvas, Size size) => canvas.drawImageRect(
    imagem,
    origem,
    Offset.zero & size,
    Paint()..filterQuality = FilterQuality.medium,
  );
  @override
  bool shouldRepaint(_Foto old) => old.origem != origem || old.imagem != imagem;
}
