import 'package:material_ui/material_ui.dart';

import 'package:ceramica_lab/core/theme/app_colors.dart';
import 'package:ceramica_lab/core/utils/responsive.dart';

class AuthBackground extends StatelessWidget {
  final Widget child;

  const AuthBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final scale = Responsive.scale(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            // Ondas superior e inferior
            const Positioned.fill(child: CustomPaint(painter: _WavePainter())),

            // Ramo decorativo superior
            Positioned(
              top: 0,
              right: 0,
              child: Image.asset(
                'assets/images/ramo_superior.png',
                width: 98 * scale,
                height: 156 * scale,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
            ),

            // Conteúdo de cada ecrã
            Positioned.fill(child: child),
          ],
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.wave
      ..style = PaintingStyle.fill;

    final scaleX = size.width / 390;

    // Onda superior
    canvas.save();
    canvas.scale(scaleX, 1);

    final topWave = Path()
      ..moveTo(0, 0)
      ..lineTo(390, 0)
      ..lineTo(390, 96)
      ..cubicTo(351, 104, 321, 107, 279, 98)
      ..cubicTo(232, 88, 213, 89, 176, 101)
      ..cubicTo(132, 116, 87, 104, 56, 94)
      ..cubicTo(35, 87, 19, 89, 0, 96)
      ..close();

    canvas.drawPath(topWave, paint);
    canvas.restore();

    // Onda inferior
    canvas.save();
    canvas.translate(0, size.height - 94);
    canvas.scale(scaleX, 1);

    final bottomWave = Path()
      ..moveTo(0, 11.6627)
      ..cubicTo(38, 17.5439, 70, 19.7494, 109, 12.3978)
      ..cubicTo(152, 4.31112, 180, 5.04627, 221, 15.3384)
      ..cubicTo(264, 26.3658, 300, 18.2791, 333, 10.1924)
      ..cubicTo(355, 5.04627, 372, 5.04627, 390, 7.98689)
      ..lineTo(390, 94)
      ..lineTo(0, 94)
      ..close();

    canvas.drawPath(bottomWave, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) {
    return false;
  }
}
