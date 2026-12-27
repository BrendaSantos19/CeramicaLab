import 'editar_perfil.dart';
import '../../core/theme/app_colors.dart';

import 'package:ceramica_lab/core/utils/responsive.dart';

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:ceramica_lab/services/perfil_service.dart';
import 'package:ceramica_lab/core/theme/app_text_styles.dart';
import 'package:ceramica_lab/screens/home/score_card.dart';

import 'medalhas_perfil.dart';
import 'temas_perfil.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({
    super.key,
    required this.servico,
    required this.nome,
    required this.sair,
    required this.aSair,
  });
  final PerfilService servico;
  final String nome;
  final VoidCallback sair;
  final bool aSair;
  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  late Future<Perfil> carga = carregar();
  Future<Uint8List?>? foto;
  Future<Perfil> carregar() async {
    final p = await widget.servico.carregar();
    if (mounted) {
      foto = widget.servico.fotografia(p).catchError((Object _) => null);
    }
    return p;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limites) {
      final margem = limites.maxWidth >= 390 && limites.maxWidth < 600
          ? 26.0
          : 16.0;
      final tablet = Responsive.isTablet(context) && limites.maxWidth >= 600;
      final intervalo = SizedBox(height: tablet ? 20 : 12);
      final texto = AppTextStyles.body.copyWith(fontSize: tablet ? 18 : 14);
      return Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  margem,
                  tablet && limites.maxHeight > 600 ? 40 : 16,
                  margem,
                  margem,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: tablet ? 610 : 520),
                  child: FutureBuilder<Perfil>(
                    future: carga,
                    builder: (context, s) {
                      final p = s.data;
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (p != null)
                            ClipOval(
                              child: SizedBox.square(
                                dimension: tablet ? 140 : 96,
                                child: FutureBuilder<Uint8List?>(
                                  future: foto,
                                  builder: (context, f) {
                                    final padrao = Image.asset(
                                      Perfil.imagemPadrao,
                                      fit: BoxFit.cover,
                                    );
                                    return f.data == null
                                        ? padrao
                                        : Image.memory(
                                            f.data!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) => padrao,
                                          );
                                  },
                                ),
                              ),
                            ),
                          Text(
                            p?.nome ?? widget.nome,
                            style: AppTextStyles.pageTitle.copyWith(
                              fontSize: tablet ? 32 : 28,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (s.hasError) ...[
                            const Text('Não foi possível carregar o perfil.'),
                            TextButton(
                              onPressed: () =>
                                  setState(() => carga = carregar()),
                              child: const Text('Tentar novamente'),
                            ),
                          ] else if (p == null)
                            const CircularProgressIndicator()
                          else ...[
                            intervalo,
                            OutlinedButton.icon(
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Editar perfil'),
                              onPressed: () async {
                                await showDialog<bool>(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (_) => EditarPerfil(
                                    perfil: p,
                                    servico: widget.servico,
                                    atual: foto,
                                    aoGuardar: (nome, id, bytes) {
                                      if (!mounted) return;
                                      setState(() {
                                        if (bytes != null) {
                                          foto = Future.value(bytes);
                                        }
                                        carga = Future.value(
                                          Perfil(
                                            id: p.id,
                                            nome: nome,
                                            nivel: p.nivel,
                                            pontos: p.pontos,
                                            totalMedalhas: p.totalMedalhas,
                                            uploadId: id ?? p.uploadId,
                                            temas: p.temas,
                                          ),
                                        );
                                      });
                                      ScaffoldMessenger.of(
                                        this.context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Perfil atualizado com sucesso.',
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                            intervalo,
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Nível atual',
                                      style: AppTextStyles.pageTitle.copyWith(
                                        fontSize: tablet ? 21 : 18,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      p.nivel.titulo,
                                      style: texto,
                                      textAlign: TextAlign.right,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Image.asset(
                                    p.nivel.icone,
                                    width: tablet ? 40 : 32,
                                  ),
                                ],
                              ),
                            ),
                            intervalo,
                            ScoreCard(pontos: p.pontos),
                            intervalo,
                            MedalhasPerfil(servico: widget.servico),
                            intervalo,
                            TemasPerfil(servico: widget.servico, perfil: p),
                          ],
                          const SizedBox(height: 12),
                          if (widget.aSair)
                            const CircularProgressIndicator()
                          else
                            OutlinedButton.icon(
                              onPressed: widget.sair,
                              icon: const Icon(Icons.logout),
                              label: const Text('Terminar sessão'),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}
