import 'package:material_ui/material_ui.dart';

import '../../services/atividade.dart';
import '../../navigation/navegacao.dart';
import '../../widgets/campo_envio.dart';
import '../../widgets/capa_modelo.dart';
import 'guias.dart';
import 'missao.dart';
import '../../services/catalogo.dart';
import '../../core/utils/texto_catalogo.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../services/auth_service.dart';

class Conversas extends StatefulWidget {
  const Conversas(this.api, {super.key, this.atualizar});
  final VoidCallback? atualizar;
  final Atividade api;
  @override
  State<Conversas> createState() => _ConversasState();
}

class _ConversasState extends State<Conversas> {
  late Future<List<Dados>> carga = ler();
  Future<List<Dados>> ler() async {
    final pecas = (await widget.api.pedir('/submissoes') as List).cast<Dados>();
    pecas.sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));
    final unicas = <int, Dados>{};
    for (final p in pecas) {
      if (p['conversa_id'] is int && p['modelo']?['titulo'] is String) {
        unicas[p['conversa_id']] = p;
      }
    }
    return unicas.values.toList().reversed.toList();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 650),
      child: FutureBuilder<List<Dados>>(
        future: carga,
        builder: (context, s) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 32),
            children: [
              Text('Conversas', style: AppTextStyles.pageTitle),
              const SizedBox(height: 12),
              if (s.hasError)
                TextButton(
                  onPressed: () => setState(() => carga = ler()),
                  child: const Text(
                    'Não foi possível carregar. Tentar novamente',
                  ),
                )
              else if (!s.hasData)
                const LinearProgressIndicator()
              else if (s.data!.isEmpty)
                const Text(
                  'Começa um modelo em Aprender para abrir a primeira conversa.',
                )
              else
                for (final p in s.data!)
                  Card(
                    color: AppColors.surface,
                    elevation: 0,
                    clipBehavior: Clip.antiAlias,
                    child: LinhaModelo(
                      inicio: true,
                      foto: fotoModelo(p['modelo']['titulo']),
                      title: Text(textoCatalogo(p['modelo']['titulo'])),

                      subtitle: Text(
                        p['estado_geral'] == 'Concluido'
                            ? 'Concluída'
                            : 'Em curso',
                      ),
                      onTap: () async {
                        final navegar = PaginaInterna.doContexto(context);
                        final titulo = textoCatalogo(p['modelo']['titulo']);
                        await Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => Missao(
                              api: widget.api,
                              modelo: p['modelo_id'],
                              titulo: titulo,
                              guia: Guia.procurar(titulo),
                              existente: p,
                              navegar: navegar,
                              concluida: () {},
                            ),
                          ),
                        );
                        if (mounted) widget.atualizar?.call();
                        if (mounted) {
                          setState(() => carga = ler());
                        }
                      },
                    ),
                  ),
            ],
          );
        },
      ),
    ),
  );
}

class Conversa extends StatefulWidget {
  const Conversa({
    super.key,
    required this.api,
    required this.conversa,
    required this.submissao,
  });
  final Atividade api;
  final int conversa, submissao;
  @override
  State<Conversa> createState() => _ConversaState();
}

class _ConversaState extends State<Conversa> {
  final texto = TextEditingController();
  bool ocupado = false;
  bool aResponder = false;
  String? erro;
  List<Dados> mensagens = [];
  @override
  void initState() {
    super.initState();
    ler();
  }

  @override
  void dispose() {
    texto.dispose();
    super.dispose();
  }

  Future<void> ler({bool enviar = false}) async {
    if (ocupado) return;

    final valor = texto.text.trim();

    if (enviar && valor.isEmpty) return;

    setState(() {
      ocupado = true;
      aResponder = enviar;
      erro = null;
    });

    var envioConfirmado = false;

    try {
      if (enviar) {
        await widget.api.pedir(
          '/chat/enviar',
          dados: {'submissao_id': widget.submissao, 'mensagem': valor},
        );

        if (!mounted) return;

        envioConfirmado = true;
        texto.clear();
      }

      final resultado = await widget.api.pedir('/chat/${widget.conversa}');

      if (!mounted) return;

      mensagens = (resultado as List).cast<Dados>();
    } on AuthException catch (e) {
      if (!mounted) return;

      if (envioConfirmado) {
        erro = 'Mensagem enviada. Toca aqui para atualizar.';
      } else {
        erro = switch (e.statusCode) {
          401 => 'A tua sessão expirou. Inicia sessão novamente.',
          403 => 'Ainda não tens acesso a este modelo.',
          404 => 'Não foi possível encontrar a conversa.',
          422 => 'Verifica o conteúdo da mensagem.',
          429 =>
            'Limite de utilização da IA atingido. '
                'Tenta mais tarde.',
          503 =>
            'O assistente de IA está temporariamente '
                'indisponível.',
          _ => 'Não foi possível carregar a conversa.',
        };
      }
    } catch (_) {
      if (!mounted) return;

      erro = envioConfirmado
          ? 'Mensagem enviada. Toca aqui para atualizar.'
          : 'Não foi possível confirmar a conversa. '
                'Atualiza antes de repetir.';
    } finally {
      if (mounted) {
        setState(() {
          ocupado = false;
          aResponder = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.surface,
    elevation: 0,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Chat IA',
            style: AppTextStyles.pageTitle.copyWith(fontSize: 20),
          ),
          const Text(
            'A IA pode cometer erros. '
            'A avaliação das fotografias ainda é simulada.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textPrimary,
              height: 1.4,
            ),
          ),
          if (mensagens.isNotEmpty) ...[
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ListView.builder(
                  primary: false,
                  shrinkWrap: true,
                  reverse: true,
                  itemCount: mensagens.length,
                  itemBuilder: (_, i) {
                    final m = mensagens[mensagens.length - i - 1];
                    final minha = m['remetente'] == 'utilizador';
                    return Align(
                      alignment: minha
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: minha
                              ? AppColors.primary
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          m['mensagem'],
                          style: TextStyle(
                            color: minha ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
          if (ocupado)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      aResponder
                          ? 'A IA está a preparar a resposta...'
                          : 'A carregar a conversa...',
                      style: const TextStyle(
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (erro != null)
            TextButton(onPressed: () => ler(), child: Text(erro!)),
          const SizedBox(height: 16),
          CampoEnvio(
            controller: texto,
            dica: 'Escreve uma mensagem',
            acao: 'Enviar mensagem',
            enviar: ocupado ? null : () => ler(enviar: true),
          ),
        ],
      ),
    ),
  );
}
