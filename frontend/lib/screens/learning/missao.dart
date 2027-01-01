import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/atividade.dart';
import '../../core/theme/app_colors.dart';
import '../../navigation/navegacao.dart';
import '../../services/catalogo.dart';

import '../../core/theme/app_text_styles.dart';
import 'guias.dart';
import 'acabamento.dart';
import 'feedback_fotografia.dart';
import '../../services/auth_service.dart';
import 'ficha.dart';
import 'leitura.dart';
import 'conversa.dart';

class Missao extends StatefulWidget {
  const Missao({
    super.key,
    required this.api,
    required this.modelo,
    required this.titulo,
    this.guia,
    required this.concluida,
    this.escolher,
    this.navegar,
    this.existente,
  });
  final Dados? existente;
  final ValueChanged<Destino>? navegar;
  final Atividade api;
  final int modelo;
  final String titulo;
  final Guia? guia;
  final VoidCallback concluida;
  final Future<Uint8List?> Function(ImageSource)? escolher;
  @override
  State<Missao> createState() => _MissaoState();
}

class _MissaoState extends State<Missao> {
  static const etapas = [
    'Peça moldada',
    'Peça seca e lixada',
    'Peça finalizada',
  ];
  static const dicas = [
    'Fotografa a peça depois de unir todas as partes, antes de secar.',
    'Mostra a superfície seca e alisada.',
    'Mostra a peça terminada. Pintura e verniz são opcionais.',
  ];
  String? acabamento;
  int passo = 0;
  int get acumulado =>
      pontos ??
      registos.fold<int>(0, (s, e) => s + ((e['pontos'] as int?) ?? 0));
  String pontosTexto(int n) => n == 1 ? '1 ponto' : '$n pontos';
  int? conversa;
  bool repeticao = false;
  final registos = <Dados>[];
  List<Dados> anteriores = [];
  Future<void> verAnterior(int numero) async {
    final consulta = widget.api.consultar(widget.modelo, numero);
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Missão anterior'),
          scrollable: true,
          content: FutureBuilder<Dados>(
            future: consulta,
            builder: (_, s) {
              if (s.hasError) {
                return const Text('Não foi possível consultar a missão.');
              }
              if (!s.hasData) return const LinearProgressIndicator();
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [for (final e in s.data!['etapas']) resultado(e)],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Fechar'),
            ),
          ],
        );
      },
    );
  }

  Widget resultado(Dados e) {
    final indice = Atividade.tipos.indexOf(e['tipo_etapa']);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.check_circle_outline),
      title: Text(indice < 0 ? 'Etapa' : etapas[indice]),
      subtitle: Text(e['feedback'] ?? 'Etapa registada'),
      trailing: e['pontos'] == null ? null : Text("${e['pontos']} pts"),
    );
  }

  int? id, upload, pontos;
  Uint8List? foto, adicional;
  int? uploadExtra;
  Dados? avaliacao;

  void limparAvaliacao() {
    avaliacao = null;
    adicional = null;
    uploadExtra = null;
  }

  bool ocupado = false, erro = false;
  String? aviso, envio;
  @override
  void initState() {
    super.initState();
    carregar();
  }

  Future<void> carregar() async {
    setState(() {
      ocupado = true;
      erro = false;
      aviso = null;
    });
    try {
      final lista = await widget.api.historico(widget.modelo);
      anteriores = lista.where((e) => e['pontuacao_final'] is int).toList();
      id ??= widget.existente?['id'];
      conversa ??= widget.existente?['conversa_id'];
      if (widget.existente != null) {
        repeticao = anteriores.any((a) => (a['id'] as int) < id!);
      }
      final peca = id == null
          ? await widget.api.abrir(widget.modelo)
          : await widget.api.consultar(widget.modelo, id!);
      conversa ??= peca['conversa_id'];
      if (peca['repeticao'] != null) repeticao = peca['repeticao'] == true;
      {
        registos
          ..clear()
          ..addAll((peca['etapas'] as List).cast<Dados>());
        final feitas = (peca['etapas'] as List)
            .map((e) => e['tipo_etapa'])
            .toSet();
        if (feitas.length > 3 ||
            !feitas.containsAll(Atividade.tipos.take(feitas.length))) {
          throw const FormatException();
        }
        if (passo != feitas.length || id != peca['id']) {
          limparAvaliacao();
          foto = null;
          upload = null;
        }
        id = peca['id'];
        passo = feitas.length;
        pontos = peca['pontuacao_final'];
      }
    } catch (_) {
      erro = true;
      aviso = 'Não foi possível confirmar o progresso. Verifica a ligação.';
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  Future<void> escolherOrigem({bool extra = false}) async {
    final origem = await showDialog<ImageSource>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(
          'Enviar fotografia',
          style: AppTextStyles.pageTitle.copyWith(fontSize: 24),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(dicas[passo]),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, ImageSource.gallery),
              child: const Text('Escolher fotografia'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, ImageSource.camera),
              child: const Text('Fotografar peça'),
            ),
          ],
        ),
      ),
    );
    if (mounted && origem != null) await selecionar(origem, extra);
  }

  Future<void> selecionar(ImageSource origem, bool extra) async {
    setState(() {
      ocupado = true;
      aviso = null;
    });
    try {
      Uint8List? nova;
      if (widget.escolher != null) {
        nova = await widget.escolher!(origem);
      } else {
        final ficheiro = await ImagePicker().pickImage(
          source: origem,
          maxWidth: 1500,
          maxHeight: 1500,
          imageQuality: 82,
          requestFullMetadata: false,
        );
        nova = await ficheiro?.readAsBytes();
      }
      if (nova == null) return;
      if (nova.isEmpty || nova.length > 2097152) {
        aviso = 'Escolhe uma imagem até 2 MB.';
        return;
      }
      limparAvaliacao();
      if (extra) {
        adicional = nova;
      } else {
        foto = nova;
        upload = null;
      }
    } catch (_) {
      aviso = 'Não foi possível abrir a imagem. Verifica as permissões.';
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  Future<void> enviar() async {
    if (id == null || ocupado || foto == null) return;
    setState(() {
      ocupado = true;
      aviso = null;
    });
    try {
      envio = avaliacao == null ? 'A enviar fotografia…' : 'A guardar etapa…';
      upload ??= await widget.api.imagem(foto!, 'etapa');
      if (adicional != null) {
        uploadExtra ??= await widget.api.imagem(adicional!, 'etapa');
      }
      final recibo = avaliacao?['avaliacao_id'] as String?;
      if (mounted && recibo == null) {
        setState(() => envio = 'A avaliar a peça…');
      }
      final resposta = await widget.api.enviarEtapa(
        id!,
        passo,
        upload!,
        adicional: uploadExtra,
        avaliacaoId: recibo,
        acabamento: passo == 2 ? acabamento : null,
      );
      if (recibo == null) {
        if (resposta['feedback'] is! String ||
            resposta['melhoria'] is! String ||
            resposta['estado'] is! String) {
          throw const FormatException();
        }
        avaliacao = resposta;
        return;
      }
      limparAvaliacao();
      final etapa = resposta['data'];
      if (etapa is! Dados ||
          etapa['tipo_etapa'] != Atividade.tipos[passo] ||
          etapa['pontos'] is! int ||
          (passo == 2 && resposta['pontuacao_final'] is! int)) {
        throw const FormatException();
      }

      repeticao = resposta['repeticao'] == true || repeticao;
      registos.add(etapa);
      acabamento = null;
      passo++;
      foto = null;
      upload = null;
      pontos = resposta['pontuacao_final'];
      if (passo == 3 && mounted) widget.concluida();
      aviso = 'Etapa registada com sucesso.';
    } on AuthException catch (e) {
      erro = e.statusCode == 409 || (avaliacao != null && e.statusCode >= 500);
      if (e.statusCode == 410) avaliacao = null;
      aviso = switch (e.statusCode) {
        410 => 'A avaliação expirou. Envia novamente para avaliar.',
        423 => 'Já existe um pedido em curso. Aguarda e tenta novamente.',
        429 when e.codigo == 'limite_diario' => 'Limite diário de IA atingido. Tenta novamente depois da meia-noite, hora de Lisboa.',
        422 when e.codigo == 'foto_repetida' =>
          'Fotografia repetida. Escolhe outra fotografia da etapa atual.',
        429 => 'Limite de pedidos atingido. Tenta mais tarde.',
        422 => 'Verifica as fotografias. Usa ângulos diferentes.',
        503 => 'Avaliação indisponível. Tenta mais tarde.',
        _ => 'Não foi possível confirmar a etapa. Verifica o progresso.',
      };
    } catch (_) {
      erro = avaliacao != null;
      aviso = erro
          ? 'Envio por confirmar. Verifica o progresso antes de repetir.'
          : 'Ligação interrompida. Verifica a ligação e volta a enviar.';
    } finally {
      envio = null;
      if (mounted) setState(() => ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !ocupado,
    child: PaginaInterna(
      destino: Destino.chat,
      navegar: widget.navegar,
      ocupado: ocupado,
      titulo: widget.titulo,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 18),
                  Text(
                    'Progresso ${(passo * 100 / 3).round()}% · ${pontosTexto(acumulado)}',
                    style: AppTextStyles.body.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: ocupado ? null : passo / 3,
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  const SizedBox(height: 18),
                  if (aviso != null && (erro || foto == null))
                    Text(aviso!, semanticsLabel: aviso),
                  if (repeticao)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        'Modo de prática · Recebes feedback em todas as etapas, sem acumular novos pontos.',
                      ),
                    ),
                  if (conversa != null && id != null)
                    Conversa(
                      api: widget.api,
                      conversa: conversa!,
                      submissao: id!,
                    ),
                  if (anteriores.isNotEmpty)
                    ExpansionTile(
                      title: const Text('Missões concluídas'),
                      children: [
                        for (final item in anteriores)
                          ListTile(
                            title: Text("Missão #${item['id']}"),
                            subtitle: Text("${item['pontuacao_final']} pontos"),
                            onTap: ocupado
                                ? null
                                : () => verAnterior(item['id']),
                          ),
                      ],
                    ),
                  if (erro)
                    FilledButton(
                      onPressed: ocupado ? null : carregar,
                      child: const Text('Verificar progresso'),
                    )
                  else ...[
                    if (passo == 3) ...[
                      Text('Missão concluída', style: AppTextStyles.pageTitle),

                      FilledButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          widget.existente == null
                              ? 'Voltar à aula'
                              : 'Voltar às conversas',
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      'Submissão por etapas',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.sectionTitle,
                    ),
                    if (passo < 3)
                      Text(
                        'Etapa ${passo + 1} de 3',
                        textAlign: TextAlign.center,
                      ),
                    const SizedBox(height: 8),
                    for (final (n, nome) in etapas.indexed)
                      Card(
                        elevation: 0,
                        color: AppColors.surface,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${n + 1}. $nome${n < passo ? " • Enviada" : ""}',
                                      style: AppTextStyles.pageTitle.copyWith(
                                        fontSize: 17,
                                      ),
                                    ),
                                    Text(
                                      n < passo
                                          ? pontosTexto(
                                              registos[n]['pontos'] ?? 0,
                                            )
                                          : n > passo
                                          ? 'Conclui a etapa anterior.'
                                          : dicas[n],
                                    ),
                                    if (n < passo)
                                      if (registos[n]['feedback']
                                          case final String feedback)
                                        Text(feedback),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (n == passo)
                                FilledButton(
                                  onPressed: ocupado ? null : escolherOrigem,
                                  child: Text(
                                    foto == null
                                        ? 'Enviar foto'
                                        : 'Alterar foto',
                                  ),
                                )
                              else if (n < passo)
                                const Icon(Icons.check_circle_outline)
                              else
                                const Chip(label: Text('Bloqueada')),
                            ],
                          ),
                        ),
                      ),
                    if (foto != null) ...[
                      Image.memory(
                        foto!,
                        height: 220,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) =>
                            const Text('Imagem indisponível'),
                      ),
                      if (passo == 2)
                        EscolhaAcabamento(
                          valor: acabamento,
                          alterar: ocupado
                              ? null
                              : (v) => setState(() {
                                  if (v != acabamento) limparAvaliacao();
                                  acabamento = v;
                                }),
                        ),
                      if (adicional != null)
                        Image.memory(
                          adicional!,
                          height: 140,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) =>
                              const Text('Imagem indisponível'),
                        ),
                      if (aviso != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(aviso!, textAlign: TextAlign.center),
                          ),
                        ),
                      if (envio != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Column(
                            children: [
                              const LinearProgressIndicator(),
                              const SizedBox(height: 10),
                              Semantics(liveRegion: true, child: Text(envio!)),
                            ],
                          ),
                        ),
                      if (avaliacao case final a?) ...[
                        FeedbackFotografia(
                          estado: a['estado'],
                          feedback: a['feedback'],
                          melhoria: a['melhoria'],
                          escolher: ocupado
                              ? null
                              : () => escolherOrigem(
                                  extra: a['estado'] == 'fotografia_adicional',
                                ),
                        ),
                        if (a['estado'] == 'avaliada') ...[
                          Text(
                            "Avaliação: ${a['percentagem'].toString().replaceAll('.', ',')} %",
                            textAlign: TextAlign.center,
                          ),
                          if (a['avaliacao_id'] != null) ...[
                            const Text(
                              'Confirma em 15 minutos para registar a etapa.',
                              textAlign: TextAlign.center,
                            ),
                            FilledButton(
                              onPressed: ocupado ? null : enviar,
                              child: const Text('Confirmar etapa'),
                            ),
                          ] else
                            const Text(
                              'Precisas de pelo menos 50 % para avançar. Melhora a peça e envia outra fotografia.',
                            ),
                          TextButton(
                            onPressed: ocupado ? null : escolherOrigem,
                            child: const Text('Melhorar e tentar novamente'),
                          ),
                        ],
                      ] else
                        FilledButton(
                          onPressed: ocupado ? null : enviar,
                          child: const Text('Enviar fotografia'),
                        ),
                    ],
                    const SizedBox(height: 12),
                    if (widget.guia case final guia?) ...[
                      Leitura(guia.leitura, key: ValueKey(widget.modelo)),
                      const SizedBox(height: 8),
                      Ficha(guia),
                    ] else if (passo < 3)
                      Leitura(dicas[passo]),
                    const SizedBox(height: 30),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
