import 'package:ceramica_lab/core/utils/texto_catalogo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ceramica_lab/services/perfil_service.dart';
import 'package:ceramica_lab/services/catalogo.dart';
import 'package:ceramica_lab/core/theme/app_colors.dart';
import 'package:ceramica_lab/core/theme/app_text_styles.dart';

class TemasPerfil extends StatefulWidget {
  const TemasPerfil({super.key, required this.servico, required this.perfil});
  final PerfilService servico;
  final Perfil perfil;
  @override
  State<TemasPerfil> createState() => _TemasPerfilState();
}

class _TemasPerfilState extends State<TemasPerfil> {
  late Future<List<Dados>> carga = obter();
  late final escolhidos = widget.perfil.temas.map((t) => t.id).toSet();
  bool ocupado = false;
  Future<List<Dados>> obter() => widget.servico.temasDisponiveis();

  Future<void> alterar(int id, bool adicionar) async {
    if (ocupado) return;
    setState(() => ocupado = true);
    try {
      await widget.servico.alterarTema(widget.perfil.id, id, adicionar);
      if (!mounted) return;
      if (adicionar) {
        escolhidos.add(id);
      } else {
        escolhidos.remove(id);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível confirmar a alteração. Volte a abrir o perfil.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => ocupado = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Temas de interesse',
          style: AppTextStyles.pageTitle.copyWith(fontSize: 21),
        ),
        const SizedBox(height: 10),
        FutureBuilder<List<Dados>>(
          future: carga,
          builder: (context, s) {
            if (s.hasError) {
              return TextButton(
                onPressed: () => setState(() => carga = obter()),
                child: const Text(
                  'Não foi possível carregar os temas. Tentar novamente',
                ),
              );
            }
            if (!s.hasData) return const LinearProgressIndicator();
            if (s.data!.isEmpty) return const Text('Sem temas disponíveis.');
            return Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final tema in s.data!)
                  FilterChip(
                    label: Text(textoCatalogo(tema['nome'])),
                    selected: escolhidos.contains(tema['id']),
                    onSelected: ocupado
                        ? null
                        : (valor) => alterar(tema['id'] as int, valor),
                  ),
              ],
            );
          },
        ),
        if (ocupado) const LinearProgressIndicator(),
      ],
    ),
  );
}
