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
  late final InicioService inicioService = InicioService(widget.auth);
  late final PerfilService perfilService = PerfilService(widget.auth);
  late Future<List<Dados>> carga = widget.api.modelos();
  String? tema;
  void atualizar() => setState(() {
    tema = null;
    carga = widget.api.modelos();
  });

  void detalhe(Dados m) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(m['tema']['nome'], style: Theme.of(ctx).textTheme.labelLarge),
            Text(m['titulo'], style: Theme.of(ctx).textTheme.headlineMedium),
            const SizedBox(height: 12),
            Text(m['descricao']),
            const SizedBox(height: 20),
            Text(
              "${m['nivel']['nome']}   ·   Até ${m['pontuacao_maxima']} pontos",
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Voltar ao catálogo'),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Navegacao(
    nome: widget.nome,
    sair: widget.onLogout,
    aSair: widget.aSair,
    perfil: (_) => PerfilScreen(
      servico: perfilService,
      nome: widget.nome,
      sair: widget.onLogout,
      aSair: widget.aSair,
    ),
    inicio: (onAprender) => HomeScreen(
      servico: inicioService,
      onAprender: onAprender,
      onAbrirModelo: detalhe,
    ),
    catalogo: Builder(
      builder: (_) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: FutureBuilder<List<Dados>>(
            future: carga,
            builder: (ctx, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (s.hasError || s.data!.isEmpty) {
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
              final modelos = s.data!;
              final temas = modelos
                  .map((m) => m['tema']['nome'] as String)
                  .toSet();
              final visiveis = modelos.where(
                (m) => tema == null || m['tema']['nome'] == tema,
              );
              return ListView(
                padding: const EdgeInsets.all(20),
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
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final t in <String?>[null, ...temas])
                        ChoiceChip(
                          label: Text(t ?? 'Todos'),
                          selected: tema == t,
                          onSelected: (_) => setState(() => tema = t),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  for (final m in visiveis)
                    Card(
                      color: AppColors.surface,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.border,
                          child: Icon(switch (m['tema']['nome']) {
                            'Animais' => Icons.pets,
                            'Flores' => Icons.local_florist,
                            'Anime' => Icons.auto_awesome,
                            _ => Icons.palette_outlined,
                          }, color: AppColors.primary),
                        ),
                        title: Text(
                          m['titulo'],
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          "${m['nivel']['nome']} · ${m['pontuacao_maxima']} pts",
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => detalhe(m),
                      ),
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
