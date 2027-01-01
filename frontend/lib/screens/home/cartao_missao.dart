import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/texto_catalogo.dart';
import '../../widgets/capa_modelo.dart';

class CartaoMissao extends StatelessWidget {
  const CartaoMissao({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.onAbrir,
  });
  final String titulo, subtitulo;
  final VoidCallback onAbrir;
  @override
  Widget build(BuildContext context) {
    final foto = fotoModelo(titulo);
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onAbrir,
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo, style: AppTextStyles.missionTitle),
                      const SizedBox(height: 3),
                      Text(subtitulo, style: AppTextStyles.sectionSubtitle),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 88,
                height: 56,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CapaModelo(foto),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
