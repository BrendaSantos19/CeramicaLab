import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

const acabamentos = {
  'natural': 'Ao natural',
  'verniz': 'Apenas verniz',
  'pintura': 'Pintura',
  'pintura_verniz': 'Pintura e verniz',
  'outro': 'Outro acabamento',
};

class EscolhaAcabamento extends StatelessWidget {
  const EscolhaAcabamento({
    super.key,
    required this.valor,
    required this.alterar,
  });
  final String? valor;
  final ValueChanged<String?>? alterar;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 14),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Como acabaste a peça?', style: AppTextStyles.sectionTitle),
        const SizedBox(height: 6),
        const Text(
          'Opcional. Todos os acabamentos podem receber a pontuação máxima.',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final item in acabamentos.entries)
              ChoiceChip(
                label: Text(item.value),
                selected: valor == item.key,
                showCheckmark: true,
                selectedColor: const Color(0xFFFFDDCA),
                backgroundColor: AppColors.surface,
                onSelected: alterar == null
                    ? null
                    : (ativo) => alterar!(ativo ? item.key : null),
              ),
          ],
        ),
      ],
    ),
  );
}
