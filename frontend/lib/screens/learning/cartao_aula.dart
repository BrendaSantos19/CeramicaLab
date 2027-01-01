import '../../widgets/capa_modelo.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/texto_catalogo.dart';
import '../../services/catalogo.dart';
import '../../services/inicio_service.dart';

class CartaoAula extends StatelessWidget {
  const CartaoAula({super.key, required this.modelo, required this.abrir});
  final Dados modelo;
  final VoidCallback? abrir;
  @override
  Widget build(BuildContext context) {
    final titulo = textoCatalogo(modelo['titulo']);
    final nivel = NivelInicio.ler(modelo['nivel']['nome']).titulo;
    final pontos = modelo['pontuacao_maxima'];
    final foto = fotoModelo(titulo);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: abrir,
          child: LayoutBuilder(
            builder: (context, c) {
              final largura = (c.maxWidth * .32).clamp(72.0, 158.0);
              return Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titulo,
                            style: AppTextStyles.pageTitle.copyWith(
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Image.asset(
                            'assets/images/divisor_botanico.png',
                            width: 128,
                            height: 14,
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$nivel · Até $pontos ${pontos == 1 ? 'ponto' : 'pontos'}',
                            style: AppTextStyles.description,
                          ),
                          if (abrir == null)
                            const Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: Wrap(
                                spacing: 4,
                                children: [
                                  Icon(
                                    Icons.lock_outline,
                                    size: 16,
                                    color: AppColors.textPrimary,
                                  ),
                                  Text(
                                    'Bloqueado',
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: largura,
                    height: c.maxWidth >= 480 ? 126 : 104,
                    child: CapaModelo(foto),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
