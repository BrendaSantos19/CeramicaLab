import '../widgets/campo_envio.dart';

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../services/atividade.dart';
import '../navigation/navegacao.dart';
import '../services/auth_service.dart';
import '../services/catalogo.dart';
import '../core/theme/app_text_styles.dart';
import '../core/theme/app_colors.dart';

class Comunidade extends StatefulWidget {
  const Comunidade(this.api, {super.key});
  final Atividade api;
  @override
  State<Comunidade> createState() => _ComunidadeState();
}

class _ComunidadeState extends State<Comunidade> {
  late Future<List<Dados>> posts;
  int? conta;
  Set<int>? seguidos;
  final pendentes = <int>{};
  Future<void> carregarSeguidos() async {
    try {
      final dados = await widget.api.pedir('/seguir');
      seguidos = (dados['seguidos'] as List).cast<int>().toSet();
    } catch (_) {
      seguidos = null;
    }
  }

  Future<void> alterar(int autor, bool seguir) async {
    if (pendentes.contains(autor)) return;
    setState(() => pendentes.add(autor));
    try {
      if (seguidos == null) {
        await carregarSeguidos();
        return;
      }
      await widget.api.pedir(
        '/seguir',
        metodo: seguir ? 'POST' : 'DELETE',
        dados: {'seguido_id': autor},
      );
      if (seguir) {
        seguidos?.add(autor);
      } else {
        seguidos?.remove(autor);
      }
    } catch (_) {
      await carregarSeguidos();
      rethrow;
    } finally {
      if (mounted) setState(() => pendentes.remove(autor));
    }
  }

  @override
  void initState() {
    super.initState();
    posts = ler();
  }

  Future<List<Dados>> ler() async {
    conta = (await widget.api.pedir('/sessao'))['id'] as int;
    await carregarSeguidos();
    return (await widget.api.pedir('/comunidade') as List).cast<Dados>();
  }

  Future<void> atualizar() async {
    setState(() => posts = ler());
    try {
      await posts;
    } catch (_) {}
  }

  Future<void> publicar() async {
    final navegar = PaginaInterna.doContexto(context);
    final enviado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => Publicar(widget.api, navegar: navegar)),
    );
    if (mounted && enviado == true) await atualizar();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 650),
      child: RefreshIndicator(
        onRefresh: atualizar,
        child: FutureBuilder<List<Dados>>(
          future: posts,
          builder: (context, s) {
            final lista = s.data ?? [];
            return ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 36),
              itemCount: lista.length + 2,
              itemBuilder: (_, i) {
                if (i == 0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Comunidade', style: AppTextStyles.pageTitle),
                      const SizedBox(height: 6),
                      const Text(
                        'Partilha as tuas criações, inspira-te e liga-te a outros artistas.',
                      ),
                      const SizedBox(height: 10),
                      if (s.connectionState != ConnectionState.done)
                        const LinearProgressIndicator()
                      else if (s.hasError)
                        TextButton(
                          onPressed: atualizar,
                          child: const Text(
                            'Não foi possível carregar. Tentar novamente',
                          ),
                        )
                      else if (lista.isEmpty)
                        const Text('Ainda não há publicações.'),
                    ],
                  );
                }
                if (i == lista.length + 1) {
                  return Center(
                    child: SizedBox(
                      width: 220,
                      child: FilledButton(
                        onPressed: publicar,
                        child: const Text('Nova publicação'),
                      ),
                    ),
                  );
                }
                final p = lista[i - 1];
                final autor = p['utilizador_id'] as int;
                return Publicacao(
                  widget.api,
                  p,
                  conta!,
                  segue: seguidos?.contains(autor),
                  pendente: pendentes.contains(autor),
                  alterar: (valor) => alterar(autor, valor),
                  key: ValueKey(p['id']),
                );
              },
            );
          },
        ),
      ),
    ),
  );
}

class Publicacao extends StatefulWidget {
  const Publicacao(
    this.api,
    this.post,
    this.conta, {
    super.key,
    required this.segue,
    required this.pendente,
    required this.alterar,
  });
  final bool? segue;
  final bool pendente;
  final Future<void> Function(bool) alterar;
  final Atividade api;
  final Dados post;
  final int conta;
  @override
  State<Publicacao> createState() => _PublicacaoState();
}

class _PublicacaoState extends State<Publicacao> {
  int get id => widget.post['id'];
  int get autor => widget.post['utilizador_id'];
  bool ocupado = false;
  bool get gostei => widget.post['gostei'] == true;
  Future<void> opcoes(bool editar) async {
    if (editar) {
      final navegar = PaginaInterna.doContexto(context);
      final resultado = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              Publicar(widget.api, post: widget.post, navegar: navegar),
        ),
      );
      if (mounted && resultado == true) setState(() => tentativa++);
      return;
    }
    var motivo = '';
    final enviar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, atualizar) => AlertDialog(
          title: const Text('Reportar publicação'),
          scrollable: true,
          content: TextField(
            maxLines: 3,
            maxLength: 140,
            decoration: const InputDecoration(
              counterText: '',
              border: OutlineInputBorder(),
              labelText: 'Motivo da denúncia',
            ),
            onChanged: (v) => atualizar(() => motivo = v.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: motivo.isEmpty ? null : () => Navigator.pop(ctx, true),
              child: const Text('Enviar denúncia'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || enviar != true) return;
    await acao(() async {
      await widget.api.pedir('/posts/$id/reportar', dados: {'motivo': motivo});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Denúncia registada para a administração.'),
          ),
        );
      }
    });
  }

  int tentativa = 0;
  int get total => widget.post['total'] ?? 0;
  List? comentarios;
  final texto = TextEditingController();
  @override
  void dispose() {
    texto.dispose();
    super.dispose();
  }

  Future<void> acao(Future<void> Function() tarefa, {String? repetida}) async {
    if (ocupado) return;
    setState(() => ocupado = true);
    try {
      await tarefa();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is AuthException && e.statusCode == 400 && repetida != null
                  ? repetida
                  : 'Não foi possível concluir. Verifica a ligação.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  Future<void> detalhes() async {
    if (comentarios != null) {
      FocusScope.of(context).unfocus();
      comentarios = null;
      return;
    }
    comentarios = await widget.api.pedir('/comunidade/$id/comentarios') as List;
  }

  Future<void> gosto() async {
    final novo = await widget.api.pedir(
      gostei ? '/posts/$id/gosto' : '/gostos',
      metodo: gostei ? 'DELETE' : 'POST',
      dados: gostei ? null : {'post_id': id},
    );
    widget.post['gostei'] = novo['gostei'];
    widget.post['total'] = novo['total'];
  }

  Future<void> comentar() async {
    final mensagem = texto.text.trim();
    if (mensagem.isEmpty) return;
    final resultado = await widget.api.pedir(
      '/comentarios',
      dados: {'post_id': id, 'texto': mensagem},
    );
    if (!mounted) return;
    texto.clear();
    comentarios!.add(resultado['data']);
  }

  @override
  Widget build(BuildContext context) {
    final imagem = widget.post['upload_id'];
    return Card(
      color: AppColors.surface,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.post['nome_autor'] ?? 'Artista',
                    style: AppTextStyles.pageTitle.copyWith(fontSize: 17),
                  ),
                ),
                if (autor != widget.conta)
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.tonal(
                        onPressed: ocupado || widget.pendente
                            ? null
                            : () => acao(
                                () => widget.alterar(widget.segue != true),
                              ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.border,
                          foregroundColor: AppColors.textPrimary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          minimumSize: const Size(58, 30),
                        ),
                        child: Text(
                          widget.segue == null
                              ? 'Tentar novamente'
                              : widget.segue!
                              ? 'Deixar de seguir'
                              : 'Seguir',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(widget.post['legenda'] ?? ''),
            ),
            if (imagem is int)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  '${widget.api.auth.base}/imagens/$imagem',
                  height: MediaQuery.sizeOf(context).shortestSide >= 600
                      ? 230
                      : 140,
                  fit: BoxFit.cover,
                  cacheWidth: 900,
                  errorBuilder: (_, _, _) => Container(
                    height: 100,
                    color: AppColors.background,
                    alignment: Alignment.center,
                    child: TextButton.icon(
                      icon: const Icon(Icons.refresh),
                      label: const Text(
                        'Imagem indisponível · Tentar novamente',
                      ),
                      onPressed: () {
                        if (mounted) setState(() => tentativa++);
                      },
                    ),
                  ),
                  key: ValueKey(tentativa),
                ),
              ),

            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Tooltip(
                        message: gostei ? 'Retirar gosto' : 'Gostar',
                        child: TextButton.icon(
                          onPressed: ocupado ? null : () => acao(gosto),
                          icon: Icon(
                            gostei ? Icons.favorite : Icons.favorite_border,
                            color: gostei ? Colors.red : null,
                          ),
                          label: Text('Gostos · $total'),
                        ),
                      ),
                      Semantics(
                        expanded: comentarios != null,
                        child: OutlinedButton(
                          onPressed: ocupado ? null : () => acao(detalhes),
                          style: OutlinedButton.styleFrom(
                            shape: const StadiumBorder(),
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            backgroundColor: comentarios == null
                                ? AppColors.surface
                                : AppColors.background,
                            side: BorderSide(
                              color: comentarios == null
                                  ? AppColors.authButtonBorder
                                  : AppColors.primary,
                            ),
                          ),
                          child: const Text('Comentários'),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<bool>(
                  tooltip: 'Opções da publicação',
                  icon: const Icon(Icons.more_horiz),
                  enabled: !ocupado,
                  onSelected: opcoes,
                  itemBuilder: (_) => [
                    if (autor == widget.conta)
                      const PopupMenuItem(
                        value: true,
                        child: Text('Editar publicação'),
                      )
                    else
                      const PopupMenuItem(
                        value: false,
                        child: Text('Reportar'),
                      ),
                  ],
                ),
              ],
            ),
            if (ocupado) const LinearProgressIndicator(),
            if (comentarios != null) ...[
              if (comentarios!.isEmpty) const Text('Ainda não há comentários.'),
              for (final c in comentarios!)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c['nome_autor'] ?? 'Artista',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(c['texto']),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              CampoEnvio(
                controller: texto,
                dica: 'Escreve um comentário',
                acao: 'Enviar comentário',
                enviar: ocupado ? null : () => acao(comentar),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class Publicar extends StatefulWidget {
  const Publicar(this.api, {super.key, this.post, this.navegar});
  final ValueChanged<Destino>? navegar;
  final Dados? post;
  final Atividade api;
  @override
  State<Publicar> createState() => _PublicarState();
}

class _PublicarState extends State<Publicar> {
  late final legenda = TextEditingController(text: widget.post?['legenda']);
  bool get editar => widget.post != null;
  bool ocupado = false;
  Uint8List? foto;
  int? upload;
  String? erro;
  @override
  void dispose() {
    legenda.dispose();
    super.dispose();
  }

  Future<void> executar(bool publicar) async {
    if (ocupado) return;
    setState(() {
      ocupado = true;
      erro = null;
    });
    try {
      if (publicar) {
        final texto = legenda.text.trim();
        if (texto.isEmpty || (!editar && foto == null)) {
          erro = editar
              ? 'Escreve uma legenda.'
              : 'Escolhe uma fotografia e escreve uma legenda.';
          return;
        }
        if (foto != null) {
          upload ??= await widget.api.imagem(foto!, 'publicacao');
        }
        final resposta = await widget.api.pedir(
          editar ? "/posts/${widget.post!['id']}" : '/posts',
          metodo: editar ? 'PATCH' : 'POST',
          dados: {'legenda': texto, if (upload != null) 'upload_id': upload},
        );
        if (editar) {
          widget.post!.addAll(resposta['data'] as Dados);
        }
        if (mounted) Navigator.pop(context, true);
      } else {
        final arquivo = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 1500,
          maxHeight: 1500,
          imageQuality: 80,
          requestFullMetadata: false,
        );
        if (arquivo == null) return;
        final bytes = await arquivo.readAsBytes();
        if (bytes.length > 2097152) {
          erro = 'Escolhe uma fotografia até 2 MB.';
          return;
        }
        foto = bytes;
        upload = null;
      }
    } catch (_) {
      erro = publicar
          ? 'Publicação por confirmar. Consulta a comunidade antes de repetir.'
          : 'Não foi possível abrir a imagem.';
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !ocupado,
    child: PaginaInterna(
      navegar: widget.navegar,
      destino: Destino.comunidade,
      ocupado: ocupado,
      titulo: editar ? 'Editar publicação' : 'Nova publicação',
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              editar ? 'Altera a imagem ou a legenda.' : 'Adiciona uma fotografia da tua peça e escreve uma legenda.',
            ),
            const SizedBox(height: 22),
            Card(
              elevation: 0,
              color: AppColors.surface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      editar ? 'Fotografia da publicação' : 'Adicionar foto',
                      style: AppTextStyles.pageTitle.copyWith(fontSize: 18),
                    ),
                    if (foto != null)
                      Image.memory(foto!, height: 240)
                    else if (widget.post?['upload_id'] is int)
                      Image.network(
                        "${widget.api.auth.base}/imagens/${widget.post!['upload_id']}",
                        height: 200,
                        errorBuilder: (_, _, _) =>
                            const Text('Imagem indisponível'),
                      ),
                    OutlinedButton(
                      onPressed: ocupado ? null : () => executar(false),
                      child: const Text('Escolher fotografia'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              color: AppColors.surface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: legenda,
                  enabled: !ocupado,
                  maxLength: 1000,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    counterText: '',
                    border: OutlineInputBorder(),
                    labelText: 'Legenda',
                    hintText: 'Escreve uma legenda...',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('A fotografia e a legenda ficarão públicas.'),
            if (erro != null) Text(erro!),
            if (ocupado) const LinearProgressIndicator(),
            FilledButton(
              onPressed: ocupado ? null : () => executar(true),
              child: Text(editar ? 'Guardar alterações' : 'Publicar'),
            ),
          ],
        ),
      ),
    ),
  );
}
