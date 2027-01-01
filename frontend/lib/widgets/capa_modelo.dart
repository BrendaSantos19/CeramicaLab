import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

class LinhaModelo extends StatelessWidget {
  const LinhaModelo({
    super.key,
    required this.foto,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.inicio = false,
  });
  final String? foto;
  final Widget title, subtitle;
  final VoidCallback onTap;
  final bool inicio;
  @override
  Widget build(BuildContext context) {
    final grande = MediaQuery.sizeOf(context).shortestSide >= 600;
    final capa = SizedBox(
      width: grande ? 104 : 80,
      height: grande ? 88 : 72,
      child: CapaModelo(foto),
    );
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          if (inicio) capa,
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [title, const SizedBox(height: 4), subtitle],
              ),
            ),
          ),
          if (inicio)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(Icons.chevron_right),
            )
          else
            capa,
        ],
      ),
    );
  }
}

// Janela sobre a peça pronta. Coordenadas relativas à ficha de 690 × 920.
// O original da rosa tem metade da resolução, mas a mesma proporção.
class CapaModelo extends StatelessWidget {
  const CapaModelo(this.foto, {super.key});
  final String? foto;
  static const zonas = {
    'missao_coruja': Rect.fromLTRB(48, 148, 228, 341),
    'missao_dragao': Rect.fromLTRB(43, 146, 233, 347),
    'missao_gato': Rect.fromLTRB(46, 145, 230, 339),
    'missao_raposa': Rect.fromLTRB(46, 144, 236, 338),
    'missao_rosa': Rect.fromLTRB(36, 134, 236, 323),
  };
  static const alternativa = Center(
    child: Icon(Icons.palette_outlined, color: AppColors.primary),
  );
  @override
  Widget build(BuildContext context) {
    final zona = zonas[foto];
    if (foto == null) return alternativa;
    if (zona == null) {
      return Image.asset(
        'assets/images/$foto.png',
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => alternativa,
      );
    }
    final ficha = foto!.replaceFirst('missao_', 'ficha_');
    return ColoredBox(
      color: const Color(0xfffaf3e6),
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: zona.width,
          height: zona.height,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                left: -zona.left,
                top: -zona.top,
                width: 690,
                height: 920,
                child: Image.asset(
                  'assets/images/$ficha.jpeg',
                  cacheWidth: 864,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => Padding(
                    padding: EdgeInsets.fromLTRB(
                      zona.left,
                      zona.top,
                      690 - zona.right,
                      920 - zona.bottom,
                    ),
                    child: alternativa,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
