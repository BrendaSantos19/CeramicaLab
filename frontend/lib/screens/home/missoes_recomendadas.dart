import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../services/catalogo.dart';
import '../../services/inicio_service.dart';

class MissoesRecomendadas extends StatefulWidget {
  final InicioService servico;
  final ProgressoInicio progresso;
  final ValueChanged<Dados> onAbrir;

  const MissoesRecomendadas({
    super.key,
    required this.servico,
    required this.progresso,
    required this.onAbrir,
  });

  @override
  State<MissoesRecomendadas> createState() => _MissoesRecomendadasState();
}

class _MissoesRecomendadasState extends State<MissoesRecomendadas> {
  late Future<List<Dados>> pedido = carregar();

  Future<List<Dados>> carregar() async {
    return widget.servico.missoes(widget.progresso);
  }

  @override
  void didUpdateWidget(MissoesRecomendadas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.progresso.nivelId != oldWidget.progresso.nivelId ||
        widget.servico != oldWidget.servico) {
      pedido = carregar();
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Missões recomendadas',
        style: AppTextStyles.pageTitle.copyWith(fontSize: 19),
      ),
      const SizedBox(height: 8),
      FutureBuilder<List<Dados>>(
        future: pedido,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.all(14),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return Column(
              children: [
                const Text('Não foi possível carregar as missões.'),
                TextButton(
                  onPressed: () => setState(() {
                    pedido = carregar();
                  }),
                  child: const Text('Repetir consulta das missões'),
                ),
              ],
            );
          }
          final lista = snapshot.requireData;
          if (lista.isEmpty) {
            return const Text('Ainda não há modelos para o teu nível.');
          }
          return Column(
            children: [
              for (final modelo in lista.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: _CartaoMissao(
                    modelo: modelo,
                    nivel: widget.progresso.nivel,
                    onAbrir: () => widget.onAbrir(modelo),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}

class _CartaoMissao extends StatelessWidget {
  final Dados modelo;
  final NivelInicio nivel;
  final VoidCallback onAbrir;
  const _CartaoMissao({
    required this.modelo,
    required this.nivel,
    required this.onAbrir,
  });

  // Só usar fotografias que correspondem ao modelo do protótipo.
  static const fotos = {
    'gatinho sentado': 'missao_gato',
    'prato floral': 'missao_prato',
    'cogumelos da floresta': 'missao_cogumelos',
  };

  @override
  Widget build(BuildContext context) {
    final titulo = modelo['titulo'] as String;
    final pontos = modelo['pontuacao_maxima'] as int;
    final foto = fotos[titulo.trim().toLowerCase()];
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
                      Text(
                        titulo,
                        style: AppTextStyles.pageTitle.copyWith(fontSize: 14),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${nivel.titulo} · Até $pontos ${pontos == 1 ? 'ponto' : 'pontos'}',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 88,
                height: 56,
                child: foto == null
                    ? const Icon(
                        Icons.palette_outlined,
                        color: AppColors.primary,
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/images/$foto.png',
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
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
