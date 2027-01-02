import '../services/catalogo.dart' show Dados;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../navigation/navegacao.dart';
import '../services/produtos.dart';
import '../services/atividade.dart';

import '../services/auth_service.dart';

class VenderPeca extends StatefulWidget {
  const VenderPeca({
    super.key,
    required this.carregar,
    this.navegar,
    this.escolher,
    this.sugerir,
    this.api,
    this.editar,
    this.original,
  });
  final Dados? editar;
  final Uint8List? original;
  final Atividade? api;
  final Sugerir? sugerir;
  final Future<List<OpcaoVenda>> Function() carregar;
  final ValueChanged<Destino>? navegar;
  final Future<Uint8List?> Function()? escolher;
  @override
  State<VenderPeca> createState() => _VenderPecaState();
}

class _VenderPecaState extends State<VenderPeca> {
  late Future<List<OpcaoVenda>> consulta = widget.carregar();
  final form = GlobalKey<FormState>();
  final titulo = TextEditingController(),
      descricao = TextEditingController(),
      materiais = TextEditingController(),
      portes = TextEditingController();
  final unidades = TextEditingController(text: '1');
  final contacto = TextEditingController();
  final preco = TextEditingController();
  Sugestao? proposta;
  String? avisoPreco;
  bool aPedir = false;
  int versao = 0;
  bool aceite = false;

  @override
  void initState() {
    super.initState();
    final a = widget.editar;
    if (a == null) return;
    selecionada = (id: numeroId(a['submissao_id']), titulo: 'Peça concluída');
    titulo.text = a['titulo'];
    descricao.text = a['descricao'] ?? '';
    materiais.text = a['custo_materiais'].toString().replaceAll('.', ',');
    portes.text = a['custo_envio'].toString().replaceAll('.', ',');
    unidades.text = (a['quantidade'] ?? 1).toString();
    contacto.text = a['email_contacto'] ?? a['whatsapp'] ?? '';
    preco.text = a['preco_final'].toString().replaceAll('.', ',');
    foto = widget.original;
    upload = numeroId(a['upload_id']);
  }

  void invalidar() {
    versao++;
    if (aceite) preco.clear();
    aceite = false;
    proposta = null;
    avisoPreco = null;
  }

  Future<void> sugerir() async {
    if (aPedir || widget.sugerir == null) return;
    FocusScope.of(context).unfocus();
    final custo = centimos(materiais.text),
        envio = centimos(portes.text),
        p = selecionada;
    if (custo == null || envio == null || p == null) {
      setState(() {
        avisoPreco =
            'Escolhe uma peça e indica os custos de materiais e portes.';
      });
      return;
    }
    final atual = versao;
    setState(() {
      aPedir = true;
      avisoPreco = null;
    });
    try {
      final r = await widget.sugerir!(p.id, custo, envio);
      if (mounted && atual == versao) proposta = r;
    } on AuthException catch (e) {
      if (atual == versao) {
        avisoPreco = switch (e.statusCode) {
          429 when e.codigo == 'limite_diario' =>
            'Limite diário atingido. A quota renova-se à meia-noite de Lisboa.',
          429 => 'Demasiados pedidos. Tenta novamente mais tarde.',
          423 => 'Já existe um pedido em curso.',
          404 =>
            'Esta peça já não está disponível. Volta à Loja para atualizar.',
          422 => 'Verifica os custos e a peça selecionada.',
          503 when e.codigo == 'ia_desativada' => 'A sugestão por IA está desativada. Podes indicar o preço manualmente.',
          _ => 'Sugestão indisponível. Podes indicar o preço manualmente.',
        };
      }
    } catch (_) {
      if (atual == versao) avisoPreco = 'Não foi possível obter uma sugestão. Podes indicar o preço manualmente.';
    } finally {
      if (mounted) {
        setState(() {
          aPedir = false;
        });
      }
    }
  }

  Uint8List? foto;
  String? erro;
  bool ocupado = false;
  OpcaoVenda? selecionada;

  @override
  void dispose() {
    for (final c in [
      titulo,
      descricao,
      materiais,
      portes,
      preco,
      contacto,
      unidades,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<Uint8List?> galeria() async {
    final f = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1500,
      maxHeight: 1500,
      imageQuality: 82,
      requestFullMetadata: false,
    );
    return f?.readAsBytes();
  }

  Future<void> escolher() async {
    if (ocupado) return;
    setState(() {
      ocupado = true;
      erro = null;
    });
    try {
      final bytes = await (widget.escolher ?? galeria)();
      if (bytes == null) return;
      if (bytes.isEmpty || bytes.length > 2097152) {
        erro = 'Escolhe uma fotografia até 2 MB.';
        return;
      }
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 100);
      codec.dispose();
      foto = bytes;
      upload = null;
    } catch (_) {
      erro = 'Não foi possível abrir a imagem. Escolhe outra fotografia.';
    } finally {
      if (mounted) {
        setState(() {
          ocupado = false;
        });
      }
    }
  }

  int? upload;
  Future<void> rever() async {
    FocusScope.of(context).unfocus();
    final valido = form.currentState!.validate();
    if (foto == null) {
      setState(() {
        erro = 'Adiciona uma fotografia da peça.';
      });
    }
    if (!valido || foto == null) return;
    final custo = centimos(materiais.text)!, envio = centimos(portes.text)!;
    final valor = centimos(preco.text, preco: true)!;
    final api = widget.api;
    bool enviando = false;
    String? falha;
    final sucesso = await showDialog<bool>(
      barrierDismissible: false,
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, atualizar) {
          Future<void> enviar() async {
            if (enviando) return;
            atualizar(() {
              enviando = true;
              falha = null;
            });
            try {
              if (api != null) {
                upload ??= await api.imagem(foto!, 'produto');
                if (!ctx.mounted || !mounted) return;
                await submeterAnuncio(
                  api,
                  editar: widget.editar == null
                      ? null
                      : numeroId(widget.editar!['id']),
                  peca: selecionada!.id,
                  upload: upload!,
                  titulo: titulo.text,
                  descricao: descricao.text,
                  materiais: custo,
                  portes: envio,
                  preco: valor,
                  quantidade: int.parse(unidades.text),
                  anterior: widget.editar?['quantidade'],
                  email: emailValido(contacto.text.trim())
                      ? contacto.text.trim()
                      : null,
                  whatsapp: numeroValido(contacto.text.trim())
                      ? contacto.text.trim()
                      : null,
                );
              }
              if (ctx.mounted) Navigator.pop(ctx, true);
            } catch (e) {
              if (!ctx.mounted) return;
              atualizar(() {
                enviando = false;
                falha = switch (e) {
                  AuthException(statusCode: 400 || 404) => 'Peça indisponível ou já enviada. Volta à Loja para atualizar.',
                  AuthException(statusCode: 401 || 403) =>
                    'Verifica a sessão e o acesso à peça.',
                  AuthException(statusCode: 422 || 413) => 'Verifica os dados e a fotografia (JPEG, PNG ou WebP até 2 MB).',
                  _ => 'Não foi possível confirmar o envio. Verifica a ligação e tenta novamente.',
                };
              });
            }
          }

          return PopScope(
            canPop: !enviando,
            child: AlertDialog(
              scrollable: true,
              title: Text('Rever anúncio', style: AppTextStyles.sectionTitle),
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Image.memory(foto!, height: 200, fit: BoxFit.contain),
                  const SizedBox(height: 12),
                  Text(titulo.text.trim(), style: AppTextStyles.sectionTitle),
                  Text('Quantidade · ${unidades.text}'),
                  if (contacto.text.trim().isNotEmpty)
                    Text('Contacto · ${contacto.text.trim()}'),
                  if (widget.editar == null &&
                      titulo.text.trim() != selecionada!.titulo)
                    Text(selecionada!.titulo),
                  if (descricao.text.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(descricao.text.trim()),
                  ],
                  const Divider(height: 28),
                  Text('Materiais · ${euros(custo)}'),
                  Text('Portes · ${euros(envio)}'),
                  Text(
                    'Total de custos · ${euros(custo + envio)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Preço final · ${euros(centimos(preco.text, preco: true)!)}',
                    style: AppTextStyles.sectionTitle,
                  ),
                  const SizedBox(height: 14),
                  if (valor < custo + envio)
                    Text(
                      'O preço fica ${euros(custo + envio - valor)} abaixo dos custos.',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  Text(
                    api == null || api is LojaLocal
                        ? 'Ensaio local. Nenhum dado será enviado.'
                        : 'A peça só ficará visível na Loja após aprovação.',
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: enviando ? null : () => Navigator.pop(ctx),
                  child: const Text('Voltar a editar'),
                ),
                FilledButton(
                  onPressed: enviando ? null : enviar,
                  child: Text(
                    enviando
                        ? 'A enviar…'
                        : api == null || api is LojaLocal
                        ? 'Simular envio'
                        : 'Enviar para avaliação',
                  ),
                ),
                if (falha != null) Text(falha!),
              ],
            ),
          );
        },
      ),
    );
    if (sucesso != true || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          api == null || api is LojaLocal
              ? 'Envio simulado. Apenas nesta sessão.'
              : 'Anúncio enviado para avaliação. Aguarda aprovação.',
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  InputDecoration caixa(String label, {bool dinheiro = false}) =>
      InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: dinheiro ? '0,00' : null,
        suffixText: dinheiro ? '€' : null,
        counterText: '',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: AppColors.textSecondary),
          borderRadius: BorderRadius.circular(14),
        ),
      );

  Widget campo(
    String label,
    TextEditingController c, {
    bool dinheiro = false,
    int linhas = 1,
  }) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: TextFormField(
      controller: c,
      onChanged: dinheiro ? (_) => setState(invalidar) : null,
      decoration: caixa(label, dinheiro: dinheiro),
      maxLines: linhas,
      maxLength: c == titulo ? 150 : null,
      keyboardType: dinheiro
          ? const TextInputType.numberWithOptions(decimal: true)
          : linhas > 1
          ? TextInputType.multiline
          : TextInputType.text,
      validator: c == descricao
          ? null
          : (s) => dinheiro
                ? (centimos(s ?? '') == null
                      ? 'Indica um valor válido em euros.'
                      : null)
                : ((s ?? '').trim().isEmpty ? 'Preenche este campo.' : null),
    ),
  );

  @override
  Widget build(BuildContext context) => PaginaInterna(
    destino: Destino.loja,
    navegar: widget.navegar,
    titulo: widget.editar == null ? 'Vender peça' : 'Editar anúncio',
    ocupado: ocupado,
    child: FutureBuilder<List<OpcaoVenda>>(
      future: consulta,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final lista = snap.data ?? [];
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 42),
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(18),
              ),
              padding: const EdgeInsets.all(18),
              child: lista.isEmpty
                  ? Column(
                      children: [
                        const Icon(
                          Icons.storefront_outlined,
                          color: AppColors.primary,
                          size: 36,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          snap.hasError
                              ? 'Não foi possível consultar as peças.'
                              : 'Ainda não tens peças disponíveis para venda. Conclui uma missão em Aprender ou escolhe uma peça que ainda não tenha anúncio.',
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: () => setState(() {
                            consulta = widget.carregar();
                          }),
                          child: Text(
                            snap.hasError ? 'Tentar novamente' : 'Atualizar',
                          ),
                        ),
                      ],
                    )
                  : Form(
                      key: form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Dados da peça',
                            style: AppTextStyles.sectionTitle,
                          ),
                          const SizedBox(height: 18),
                          if (widget.editar == null)
                            DropdownButtonFormField<OpcaoVenda>(
                              isExpanded: true,
                              decoration: caixa('Peça concluída'),
                              hint: const Text('Escolher peça'),
                              items: [
                                for (final p in lista)
                                  DropdownMenuItem(
                                    value: p,
                                    child: Text(
                                      '${p.titulo} · #${p.id}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              validator: (p) => p == null
                                  ? 'Escolhe uma peça concluída.'
                                  : null,
                              onChanged: (p) {
                                if (p == null) return;
                                setState(() {
                                  if (selecionada != p) {
                                    if (titulo.text.trim().isEmpty ||
                                        titulo.text == selecionada?.titulo) {
                                      titulo.text = p.titulo;
                                    }
                                    if (selecionada != null) foto = null;
                                    erro = null;
                                    invalidar();
                                    selecionada = p;
                                  }
                                });
                              },
                            ),
                          campo('Título', titulo),
                          campo('Descrição (opcional)', descricao, linhas: 3),
                          campo(
                            'Custo dos materiais',
                            materiais,
                            dinheiro: true,
                          ),
                          campo('Portes', portes, dinheiro: true),
                          const SizedBox(height: 22),
                          Text(
                            'Fotografia da peça',
                            style: AppTextStyles.sectionTitle,
                          ),
                          const SizedBox(height: 10),
                          if (foto != null)
                            Image.memory(
                              foto!,
                              height: 190,
                              fit: BoxFit.contain,
                            ),
                          if (erro != null)
                            Text(
                              erro!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          OutlinedButton.icon(
                            onPressed: ocupado ? null : escolher,
                            icon: const Icon(Icons.photo_library_outlined),
                            label: Text(
                              foto == null
                                  ? 'Adicionar fotografia'
                                  : 'Alterar fotografia',
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: contacto,
                            keyboardType: TextInputType.emailAddress,
                            decoration: caixa('Email ou WhatsApp')
                                .copyWith(hintText: 'nome@exemplo.pt ou +351…'),
                            validator: (v) =>
                                emailValido(v!.trim()) || numeroValido(v.trim())
                                ? null
                                : 'Indica um email ou número válido com indicativo.',
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.api == null || widget.api is LojaLocal
                                ? 'Ensaio local · usa um contacto de teste.'
                                : 'O contacto será partilhado com compradores autenticados após aprovação.',
                            style: AppTextStyles.caption,
                          ),
                          const SizedBox(height: 18),
                          TextFormField(
                            controller: unidades,
                            keyboardType: TextInputType.number,
                            decoration: caixa('Quantidade disponível'),
                            validator: (v) =>
                                RegExp(r'^[1-9][0-9]{0,3}$').hasMatch(v ?? '')
                                ? null
                                : 'Indica entre 1 e 9999 unidades.',
                          ),
                          const Divider(height: 24),
                          Text(
                            'Preço de venda',
                            style: AppTextStyles.sectionTitle,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Indica o valor por unidade com portes incluídos ou pede uma sugestão.',
                          ),
                          const SizedBox(height: 12),
                          if (widget.sugerir != null && proposta == null)
                            OutlinedButton.icon(
                              onPressed: aPedir || ocupado ? null : sugerir,
                              icon: const Icon(Icons.auto_awesome_outlined),
                              label: Text(
                                aPedir ? 'A calcular…' : 'Sugerir preço com IA',
                              ),
                            ),
                          if (aPedir) const LinearProgressIndicator(),
                          if (avisoPreco != null)
                            Semantics(
                              liveRegion: true,
                              child: Text(avisoPreco!),
                            ),
                          if (proposta case final r?)
                            Container(
                              margin: const EdgeInsets.only(top: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    r.simulada
                                        ? 'Sugestão simulada'
                                        : 'Sugestão de preço da IA',
                                    style: AppTextStyles.sectionTitle,
                                  ),
                                  Text(
                                    euros(r.preco),
                                    style: AppTextStyles.pageTitle,
                                  ),
                                  Text(r.motivo),
                                  TextButton(
                                    onPressed: aceite
                                        ? null
                                        : () => setState(() {
                                            preco.text = euros(r.preco)
                                                .replaceFirst(' €', '');
                                            aceite = true;
                                          }),
                                    child: Text(
                                      aceite
                                          ? 'Sugestão aceite'
                                          : 'Aceitar sugestão',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 18),
                          TextFormField(
                            controller: preco,
                            decoration: caixa(
                              'Preço por unidade com portes',
                              dinheiro: true,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setState(() {
                              aceite = false;
                            }),
                            validator: (v) {
                              final n = centimos(v ?? '', preco: true);
                              return n == null || n <= 0
                                  ? 'Indica um preço válido superior a zero.'
                                  : null;
                            },
                          ),
                          if ((centimos(preco.text, preco: true) ?? 0) > 0 &&
                              (centimos(preco.text, preco: true) ?? 0) <
                                  (centimos(materiais.text) ?? 0) +
                                      (centimos(portes.text) ?? 0))
                            const Text(
                              'Atenção, o preço indicado não cobre os custos.',
                            ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: ocupado || aPedir ? null : rever,
                            child: const Text('Rever anúncio'),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Os dados ficam neste ecrã até saíres.',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        );
      },
    ),
  );
}
