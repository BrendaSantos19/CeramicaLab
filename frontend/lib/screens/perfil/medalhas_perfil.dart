import 'package:ceramica_lab/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ceramica_lab/services/perfil_service.dart';
import 'package:ceramica_lab/core/theme/app_text_styles.dart';

class MedalhasPerfil extends StatefulWidget {
  const MedalhasPerfil({super.key, required this.servico});
  final PerfilService servico;
  @override
  State<MedalhasPerfil> createState() => _MedalhasPerfilState();
}

class _MedalhasPerfilState extends State<MedalhasPerfil> {
  late Future<List<MedalhaPerfil>> carga = widget.servico.medalhas();
  @override
  Widget build(BuildContext context) => FutureBuilder<List<MedalhaPerfil>>(
    future: carga,
    builder: (context, s) {
      if (s.hasError) {
        return Column(
          children: [
            const Text('Não foi possível carregar as medalhas.'),
            TextButton(
              onPressed: () =>
                  setState(() => carga = widget.servico.medalhas()),
              child: const Text('Tentar novamente'),
            ),
          ],
        );
      }
      if (!s.hasData) return const CircularProgressIndicator();
      final lista = s.data!;
      if (lista.isEmpty) return const Text('Sem medalhas disponíveis.');
      final total = lista.where((m) => m.desbloqueada).length;
      return Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Medalhas conquistadas',
                      style: AppTextStyles.pageTitle.copyWith(fontSize: 21),
                    ),
                  ),
                  Text(
                    '$total/${lista.length}',
                    style: AppTextStyles.body.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, c) {
                  final colunas =
                      c.maxWidth >= 300 &&
                          c.maxWidth >=
                              22 * MediaQuery.textScalerOf(context).scale(13)
                      ? 4
                      : c.maxWidth >= 210
                      ? 2
                      : 1;
                  final largura = c.maxWidth / colunas;
                  return Wrap(
                    runSpacing: 14,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final m in lista)
                        SizedBox(
                          width: largura,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => detalhes(context, m),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Stack(
                                  alignment: Alignment.bottomRight,
                                  children: [
                                    Opacity(
                                      opacity: m.desbloqueada ? 1 : 0.55,
                                      child: imagem(
                                        m,
                                        largura.clamp(48, 96).toDouble(),
                                      ),
                                    ),
                                    Icon(
                                      m.desbloqueada
                                          ? Icons.check_circle
                                          : Icons.lock,
                                      semanticLabel: m.desbloqueada
                                          ? 'Conquistada'
                                          : 'Bloqueada',
                                      color: AppColors.textPrimary,
                                      size: 20,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  acentuar(m.nome),
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.body.copyWith(
                                    fontSize: largura < 90 ? 13 : 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      );
    },
  );
  Widget imagem(MedalhaPerfil m, double tamanho) => Image.asset(
    'assets/icons/medalha_${m.id}.png',
    width: tamanho,
    height: tamanho,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => Icon(Icons.emoji_events_outlined, size: tamanho),
  );
  void detalhes(BuildContext context, MedalhaPerfil m) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        scrollable: true,
        title: Column(
          children: [
            imagem(m, 96),
            Text(
              acentuar(m.nome),
              textAlign: TextAlign.center,
              style: AppTextStyles.pageTitle,
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              m.desbloqueada ? 'Conquistada' : 'Bloqueada',
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold),
            ),
            if (m.descricao?.isNotEmpty == true) ...[
              const SizedBox(height: 8),
              Text(acentuar(m.descricao!)),
            ],
            const SizedBox(height: 14),
            const Text(
              'Requisito',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              m.criterio?.isNotEmpty == true
                  ? acentuar(m.criterio!)
                  : 'Pontuação necessária · ${m.pontos}',
            ),
            if (m.data != null) ...[
              const SizedBox(height: 12),
              Text(
                'Conquistada em ${MaterialLocalizations.of(ctx).formatMediumDate(m.data!.toLocal())}',
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }
}

String acentuar(String valor) => valor
    .replaceAll('Primeira Peca', 'Primeira Peça')
    .replaceAll('primeira peca', 'primeira peça')
    .replaceAll('submissao', 'submissão')
    .replaceAll('concluida', 'concluída');
