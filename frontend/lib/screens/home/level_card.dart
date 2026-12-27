import 'package:material_ui/material_ui.dart';

import 'package:ceramica_lab/core/theme/app_colors.dart';
import 'package:ceramica_lab/core/theme/app_text_styles.dart';
import 'package:ceramica_lab/core/utils/responsive.dart';
import 'package:ceramica_lab/services/inicio_service.dart';

class LevelCard extends StatelessWidget {
  final NivelInicio nivelAtual;

  const LevelCard({super.key, required this.nivelAtual});

  @override
  Widget build(BuildContext context) {
    final scale = Responsive.scale(context);

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            'O seu nível atual',
            style: AppTextStyles.pageTitle.copyWith(fontSize: 18 * scale),
          ),

          const SizedBox(height: 12),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              for (final nivel in NivelInicio.values)
                Expanded(
                  child: _LevelItem(
                    nivel: nivel,
                    selecionado: nivel == nivelAtual,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LevelItem extends StatelessWidget {
  final NivelInicio nivel;
  final bool selecionado;

  const _LevelItem({required this.nivel, required this.selecionado});

  @override
  Widget build(BuildContext context) {
    final scale = Responsive.scale(context);

    return Semantics(
      selected: selecionado,

      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),

        decoration: BoxDecoration(
          color: selecionado ? AppColors.levelHighlight : Colors.transparent,

          borderRadius: BorderRadius.circular(14),
        ),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Image.asset(
              nivel.icone,
              width: 50 * scale,
              height: 50 * scale,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),

            const SizedBox(height: 6),

            Text(
              nivel.titulo,
              textAlign: TextAlign.center,

              style: AppTextStyles.caption.copyWith(
                fontFamily: 'Lora',
                fontSize: 11 * scale,

                fontWeight: selecionado ? FontWeight.w600 : FontWeight.w400,

                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
