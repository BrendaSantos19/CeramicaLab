import 'package:flutter/foundation.dart' show kDebugMode;

import 'services/produtos.dart';
import 'screens/loja.dart';
import 'screens/learning/detalhe_aula.dart';
import 'services/atividade.dart';
import 'screens/comunidade.dart';
import 'screens/learning/conversa.dart';

import 'package:ceramica_lab/core/utils/texto_catalogo.dart';

import 'screens/learning/cartao_aula.dart';

import 'package:material_ui/material_ui.dart';

import 'package:ceramica_lab/services/catalogo.dart';
import 'package:ceramica_lab/screens/auth/sessao.dart';
import 'package:ceramica_lab/core/theme/app_theme.dart';
import 'package:ceramica_lab/core/theme/app_colors.dart';
import 'package:ceramica_lab/core/theme/app_text_styles.dart';
import 'package:flutter/services.dart';
import 'package:ceramica_lab/services/auth_service.dart';
import 'package:ceramica_lab/navigation/navegacao.dart';
import 'package:ceramica_lab/screens/home/home_screen.dart';
import 'package:ceramica_lab/services/inicio_service.dart';
import 'package:ceramica_lab/services/perfil_service.dart';
import 'package:ceramica_lab/screens/perfil/perfil_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  runApp(const CeramicaLab());
}

class CeramicaLab extends StatelessWidget {
  final Catalogo api;
  final AuthService? auth;

  const CeramicaLab({super.key, this.api = const Catalogo(), this.auth});

  @override
  Widget build(BuildContext context) {
    final autenticacao = auth ?? AuthService(api.base);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Cerâmica Lab',
      theme: AppTheme.lightTheme,

      home: Sessao(
        auth: autenticacao,

        autenticado: (nome, sair, aSair) {
          return CatalogoPage(
            auth: autenticacao,
            api: api,
            nome: nome,
            onLogout: sair,
            aSair: aSair,
          );
        },
      ),
    );
  }
}

class CatalogoPage extends StatefulWidget {
  final Catalogo api;
  final AuthService auth;
  final String nome;
  final VoidCallback onLogout;
  final bool aSair;

  const CatalogoPage({
    super.key,
    required this.api,
    required this.auth,
    required this.nome,
    required this.onLogout,
    this.aSair = false,
  });

  @override
  State<CatalogoPage> createState() => _CatalogoPageState();
}

class _CatalogoPageState extends State<CatalogoPage> {
  late final lojaApi = kDebugMode && const bool.fromEnvironment('LOJA_ENSAIO')
      ? LojaLocal(widget.auth)
      : Atividade(widget.auth);
  late final InicioService inicioService = InicioService(widget.auth);
  late final PerfilService perfilService = PerfilService(widget.auth);
  Future<(List<Dados>, ProgressoInicio)> carregar() =>
      (widget.api.modelos(), inicioService.progresso()).wait;
  Future<(List<Dados>, ProgressoInicio)>? carga;
  void renovar() {
    if (!mounted) return;
    setState(() {
      revisao++;
      carga = null;
    });
  }

  String? tema;
  NivelInicio? dificuldade;
  void atualizar() => setState(() {
    tema = null;
    dificuldade = null;
    carga = carregar();
  });

  final scrollCatalogo = ScrollController();
  @override
  void dispose() {
    scrollCatalogo.dispose();
    super.dispose();
  }

  int revisao = 0;
  Dados? aula;
  double? posicaoCatalogo;
  void detalhe(Dados m) {
    posicaoCatalogo = scrollCatalogo.hasClients ? scrollCatalogo.offset : null;
    setState(() => aula = m);
  }

  void fecharAula() {
    final anterior = posicaoCatalogo;
    setState(() => aula = null);
    if (anterior == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scrollCatalogo.hasClients || aula != null) return;
      final destino = anterior
          .clamp(0.0, scrollCatalogo.position.maxScrollExtent)
          .toDouble();
      if (scrollCatalogo.offset != destino) scrollCatalogo.jumpTo(destino);
    });
  }

  @override
  Widget build(BuildContext context) => Navegacao(
    loja: Loja.api(lojaApi),
    comunidade: Comunidade(Atividade(widget.auth)),
    chat: Conversas(
      Atividade(widget.auth),
      atualizar: () {
        renovar();
      },
    ),
    detalhe: aula == null
        ? null
        : DetalheAula(
            modelo: aula!,
            voltar: fecharAula,
            api: Atividade(widget.auth),
            concluida: () {
              renovar();
            },
          ),
    fecharDetalhe: fecharAula,
    nome: widget.nome,
    sair: widget.onLogout,
    aSair: widget.aSair,
    perfil: (_) => PerfilScreen(
      key: ValueKey(revisao),
      servico: perfilService,
      nome: widget.nome,
      sair: widget.onLogout,
      aSair: widget.aSair,
    ),
    inicio: (onAprender) => HomeScreen(
      key: ValueKey(revisao),
      servico: inicioService,
      onAprender: onAprender,
      onAbrirModelo: detalhe,
    ),
    catalogo: Builder(
      builder: (_) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: FutureBuilder<(List<Dados>, ProgressoInicio)>(
            future: carga ??= carregar(),
            builder: (ctx, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (s.hasError || s.data!.$1.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        s.hasError
                            ? 'Não foi possível carregar o catálogo.'
                            : 'Ainda não há modelos.',
                      ),
                      TextButton(
                        onPressed: atualizar,
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                );
              }
              final modelos = s.data!.$1;
              final temas = modelos
                  .map((m) => m['tema']['nome'] as String)
                  .toSet();
              final visiveis = modelos.where((m) {
                final correspondeTema =
                    tema == null || m['tema']['nome'] == tema;

                final correspondeNivel =
                    dificuldade == null ||
                    NivelInicio.ler(m['nivel']['nome']) == dificuldade;

                return correspondeTema && correspondeNivel;
              }).toList();
              return ListView(
                controller: scrollCatalogo,
                padding: const EdgeInsets.all(22),
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'CERÂMICA LAB',
                          style: TextStyle(
                            letterSpacing: 2,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Atualizar',
                        onPressed: atualizar,
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Que peça vamos criar?',
                    style: AppTextStyles.pageTitle,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Temas',
                    style: AppTextStyles.pageTitle.copyWith(fontSize: 20),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final t in <String?>[null, ...temas])
                        ChoiceChip(
                          label: Text(textoCatalogo(t ?? 'Todos')),
                          selected: tema == t,
                          onSelected: (_) => setState(() => tema = t),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Dificuldade',
                    style: AppTextStyles.pageTitle.copyWith(fontSize: 20),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final nivel in NivelInicio.values)
                        ChoiceChip(
                          label: Text(nivel.titulo),
                          selected: dificuldade == nivel,
                          onSelected: (selecionado) {
                            setState(() {
                              dificuldade = selecionado ? nivel : null;
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (visiveis.isEmpty)
                    Column(
                      children: [
                        const SizedBox(height: 24),
                        const Icon(
                          Icons.search_off,
                          size: 44,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Não existem modelos com estes filtros.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.body,
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              tema = null;
                              dificuldade = null;
                            });
                          },
                          child: const Text('Limpar filtros'),
                        ),
                      ],
                    ),

                  for (final m in visiveis)
                    CartaoAula(
                      modelo: m,
                      abrir:
                          NivelInicio.ler(m['nivel']['nome']).index <=
                              s.requireData.$2.nivel.index
                          ? () => detalhe(m)
                          : null,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}
