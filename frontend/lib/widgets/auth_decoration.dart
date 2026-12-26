import 'package:material_ui/material_ui.dart';

import 'package:ceramica_lab/core/theme/app_colors.dart';
import 'package:ceramica_lab/core/theme/app_text_styles.dart';
import 'package:ceramica_lab/core/utils/responsive.dart';

// Cabeçalho

class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final scale = Responsive.scale(context);

    return SizedBox(
      height: 86,
      width: double.infinity,
      child: Padding(
        padding: EdgeInsets.only(left: 28 * scale, top: 24),
        child: Align(
          alignment: Alignment.topLeft,
          child: Text(
            'Cerâmica\nLab',
            style: AppTextStyles.logo.copyWith(fontSize: 15 * scale),
          ),
        ),
      ),
    );
  }
}

// Composição de cerâmica

class AuthIllustration extends StatelessWidget {
  const AuthIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final illustrationWidth = Responsive.illustrationWidth(context);

    final illustrationHeight = illustrationWidth * 285 / 390;

    return SizedBox(
      width: double.infinity,
      height: illustrationHeight,
      child: Stack(
        children: [
          // Composição central
          Align(
            alignment: Alignment.topCenter,
            child: Image.asset(
              'assets/images/composicao_ceramica.png',
              width: illustrationWidth,
              height: illustrationHeight,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          ),

          // Pedra no extremo inferior esquerdo
          Positioned(
            left: 0,
            bottom: 0,
            child: Image.asset(
              'assets/images/textura_pedra.png',
              width: illustrationWidth * 0.364,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          ),

          // Ramo no extremo inferior direito
          Positioned(
            right: 0,
            bottom: illustrationHeight * 0.065,
            child: Image.asset(
              'assets/images/ramo_inferior.png',
              width: illustrationWidth * 0.295,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          ),
        ],
      ),
    );
  }
}

// Rodapé

class AuthFooter extends StatelessWidget {
  const AuthFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 24, 12, 16),
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: const [
              _FooterItem('Quem Somos'),
              _FooterItem('Termos de Uso'),
              _FooterItem('FAQ'),
              _FooterItem('Política de Privacidade'),
            ],
          ),

          const SizedBox(height: 10),

          Image.asset(
            'assets/images/ornamento_inferior.png',
            width: 36,
            height: 19,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ],
      ),
    );
  }
}

class _FooterItem extends StatelessWidget {
  final String text;

  const _FooterItem(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
    );
  }
}
