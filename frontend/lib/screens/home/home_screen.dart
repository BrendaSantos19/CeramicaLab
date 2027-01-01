import 'package:material_ui/material_ui.dart';

import 'package:ceramica_lab/core/theme/app_text_styles.dart';
import 'package:ceramica_lab/core/utils/responsive.dart';
import 'package:ceramica_lab/services/catalogo.dart';
import 'package:ceramica_lab/services/inicio_service.dart';
import 'package:ceramica_lab/services/notificacoes_service.dart';

import 'botao_notificacoes.dart';
import 'level_card.dart';
import 'continuar.dart';
import 'score_card.dart';
import 'missoes_recomendadas.dart';

class HomeScreen extends StatefulWidget {
  final InicioService servico;
  final VoidCallback onAprender;
  final ValueChanged<Dados> onAbrirModelo;

  const HomeScreen({
    super.key,
    required this.servico,
    required this.onAprender,
    required this.onAbrirModelo,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<ProgressoInicio> progresso;
  late final NotificacoesService notificacoes;

  @override
  void initState() {
    super.initState();

    progresso = widget.servico.progresso();

    notificacoes = NotificacoesService(widget.servico.auth);
  }

  void atualizar() {
    setState(() {
      progresso = widget.servico.progresso();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 650),

        child: FutureBuilder<ProgressoInicio>(
          future: progresso,

          builder: (context, snapshot) {
            // Carregamento
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }

            // Erro de comunicação
            if (snapshot.hasError || !snapshot.hasData) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 48),

                    const SizedBox(height: 16),

                    const Text(
                      'Não foi possível carregar o progresso.',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 16),

                    ElevatedButton(
                      onPressed: atualizar,
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              );
            }

            final dados = snapshot.requireData;

            return ListView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),

              children: [
                // Apresentação
                const _HomeBanner(),

                const SizedBox(height: 20),

                // Nível atual
                LevelCard(nivelAtual: dados.nivel),

                const SizedBox(height: 20),

                // Pontuação
                ScoreCard(pontos: dados.pontos),

                const SizedBox(height: 20),

                if (dados.conta != null)
                  Continuar(
                    auth: widget.servico.auth,
                    conta: dados.conta!,
                    atualizar: atualizar,
                  ),
                // Missões recomendadas
                MissoesRecomendadas(
                  servico: widget.servico,
                  progresso: dados,
                  onAbrir: widget.onAbrirModelo,
                ),

                const SizedBox(height: 18),

                // Aprendizagem e notificações
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: widget.onAprender,
                        child: const Text(
                          'Explorar aprendizagem',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(child: BotaoNotificacoes(servico: notificacoes)),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HomeBanner extends StatelessWidget {
  const _HomeBanner();

  @override
  Widget build(BuildContext context) {
    final scale = Responsive.scale(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,

      children: [
        Expanded(
          flex: 11,

          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'CERÂMICA LAB',

                  style: AppTextStyles.loginTitle.copyWith(
                    fontSize: 24 * scale,
                  ),
                ),
              ),

              const SizedBox(height: 10),

              Image.asset(
                'assets/images/divisor_botanico.png',
                width: 140 * scale,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),

              const SizedBox(height: 10),

              Text(
                'Aprenda a criar a sua\n'
                'própria cerâmica fria',

                textAlign: TextAlign.center,

                style: AppTextStyles.loginSubtitle.copyWith(
                  fontSize: 15 * scale,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          flex: 10,

          child: Image.asset(
            'assets/images/destaque_inicio.png',
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
      ],
    );
  }
}
