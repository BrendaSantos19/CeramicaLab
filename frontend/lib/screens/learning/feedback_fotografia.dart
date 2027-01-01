import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

class FeedbackFotografia extends StatelessWidget {
  const FeedbackFotografia({
    super.key,
    required this.estado,
    required this.feedback,
    required this.melhoria,
    required this.escolher,
  });
  final String estado, feedback, melhoria;
  final VoidCallback? escolher;

  @override
  Widget build(BuildContext context) {
    final extra = estado == 'fotografia_adicional';
    final titulo = switch (estado) {
      'fotografia_adicional' => 'Mostra outro ângulo',
      'modelo_incorreto' => 'Confirma o modelo',
      'nova_fotografia' => 'Vamos tentar outra vez?',
      _ => 'Avaliação da peça',
    };
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(titulo, style: AppTextStyles.sectionTitle),
            const SizedBox(height: 12),
            Text(feedback),
            const SizedBox(height: 8),
            Text(melhoria),
            if (estado == 'nova_fotografia' ||
                extra ||
                estado == 'modelo_incorreto') ...[
              const SizedBox(height: 14),
              Text(
                extra
                    ? 'A primeira fotografia mantém-se.'
                    : 'A nova fotografia substitui a anterior.',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: escolher,
                icon: Icon(
                  extra
                      ? Icons.add_a_photo_outlined
                      : Icons.photo_camera_outlined,
                ),
                label: Text(
                  extra ? 'Adicionar fotografia' : 'Substituir fotografia',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
