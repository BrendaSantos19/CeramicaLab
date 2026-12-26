import 'package:material_ui/material_ui.dart';

import 'package:ceramica_lab/core/theme/app_colors.dart';
import 'package:ceramica_lab/core/theme/app_text_styles.dart';
import 'package:ceramica_lab/core/utils/responsive.dart';

class ScoreCard extends StatelessWidget {
  final int pontos;

  const ScoreCard({super.key, required this.pontos});

  @override
  Widget build(BuildContext context) {
    final scale = Responsive.scale(context);

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),

      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),

      child: Row(
        children: [
          Expanded(
            child: Text(
              'Score',

              style: AppTextStyles.pageTitle.copyWith(fontSize: 18 * scale),
            ),
          ),

          Flexible(
            flex: 2,

            child: Text(
              '$pontos ${pontos == 1 ? 'ponto' : 'pontos'}',

              textAlign: TextAlign.right,

              style: AppTextStyles.body.copyWith(
                fontFamily: 'Lora',
                fontSize: 20 * scale,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          const SizedBox(width: 14),

          Image.asset(
            'assets/icons/score.png',
            width: 30 * scale,
            height: 30 * scale,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ],
      ),
    );
  }
}
