import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../services/atividade.dart';
import '../services/catalogo.dart';
import '../services/produtos.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../navigation/navegacao.dart';
import 'vender_peca.dart';

String estadoAnuncio(Dados a) {
  if (a['estado_moderacao'] == 'removido') return 'Removido';
  if (a['quantidade'] == 0 && (a['vendidas'] ?? 0) > 0) return 'Vendido';
  if (a['estado'] == 'Vendido') return 'Vendido';
  if (a['estado'] != 'Disponivel') return 'Indisponível';
  return switch (a['estado_moderacao']) {
    'ativo' => 'Disponível',
    'oculto' => 'Em avaliação',
    _ => 'Indisponível',
  };
}

class MeusAnuncios extends StatefulWidget {
  const MeusAnuncios(this.api, {super.key});
  final Atividade api;
  @override
  State<MeusAnuncios> createState() => _MeusAnunciosState();
}

class _MeusAnunciosState extends State<MeusAnuncios> {
  late Future<List<Dados>> lista = carregar();
  final fotos = <int, Future<Uint8List>>{};
  bool ocupado = false;
  Future<List<Dados>> carregar() async =>
      (await widget.api.pedir('/meus-anuncios') as List).cast<Dados>();
  void atualizar() => setState(() {
    fotos.clear();
    lista = carregar();
  });
  Future<void> vender(Dados a, {bool aprovar = false}) async {
    if (ocupado) return;
    final total = a['quantidade'] as int;
    int? n;
    if (!aprovar) {
      final form = GlobalKey<FormState>();
      String valor = '1';
      n = await showDialog<int>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: const Text('Marcar como vendida'),
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${a["titulo"]} · Disponíveis: $total'),
                const SizedBox(height: 18),
                TextFormField(
                  initialValue: '1',
                  onChanged: (v) => valor = v,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Quantidade vendida',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      RegExp(r'^[1-9][0-9]{0,3}$').hasMatch(v ?? '') &&
                          int.parse(v!) <= total
                      ? null
                      : 'Indica entre 1 e $total.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Ao vender a última unidade, o anúncio sai da Loja e fica no histórico.',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) {
                  Navigator.pop(ctx, int.parse(valor));
                }
              },
              child: const Text('Confirmar venda'),
            ),
          ],
        ),
      );
      if (n == null || !mounted) return;
    }
    setState(() => ocupado = true);
    try {
      final rota = aprovar ? 'aprovar' : 'vendas';
      await widget.api.pedir(
        '/produtos/${a["id"]}/$rota',
        dados: {'anterior': total, 'quantidade': n},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              aprovar
                  ? 'Aprovação simulada.'
                  : total == n
                  ? 'Última unidade vendida. Já podes criar outro anúncio.'
                  : 'Venda registada. Restam ${total - n!} unidades.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível confirmar. Verifica a quantidade atual antes de repetir.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        ocupado = false;
        atualizar();
      }
    }
  }

  Future<void> alterar(Dados a, bool remover) async {
    if (ocupado) return;
    if (!remover) setState(() => ocupado = true);
    try {
      if (remover) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Remover anúncio?'),
            content: Text(
              'A peça «${a["titulo"]}» sairá da Loja. A missão concluída será mantida.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Confirmar remoção'),
              ),
            ],
          ),
        );
        if (ok != true || !mounted) return;
        setState(() => ocupado = true);
        await widget.api.pedir('/produtos/${a["id"]}', metodo: 'DELETE');
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Anúncio removido.')));
        }
      } else {
        final original = await fotos[numeroId(a['upload_id'])]!;
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => VenderPeca(
              api: widget.api,
              editar: a,
              original: original,
              carregar: () async => [
                (id: numeroId(a['submissao_id']), titulo: 'Peça concluída'),
              ],
            ),
          ),
        );
      }
      if (mounted) atualizar();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível concluir. Atualiza a lista e tenta novamente.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => PaginaInterna(
    destino: Destino.loja,
    navegar: null,
    titulo: 'Os meus anúncios',
    ocupado: ocupado,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: FutureBuilder<List<Dados>>(
          future: lista,
          builder: (context, s) {
            if (s.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView(
              padding: const EdgeInsets.all(18),
              children: [
                if (widget.api is LojaLocal)
                  const Text('Ensaio da Loja · dados temporários'),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: ocupado ? null : atualizar,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Atualizar'),
                  ),
                ),
                if (ocupado) const LinearProgressIndicator(),
                if (s.hasError)
                  const Text(
                    'Não foi possível carregar os anúncios. Tenta atualizar.',
                  )
                else if (s.data!.isEmpty)
                  const Text(
                    'Ainda não tens anúncios. Volta à Loja para submeter uma peça.',
                    textAlign: TextAlign.center,
                  )
                else
                  for (final a in s.data!) cartao(a),
              ],
            );
          },
        ),
      ),
    ),
  );
  Widget cartao(Dados a) {
    final estado = estadoAnuncio(a);
    final id = numeroId(a['upload_id']);
    final foto = fotos.putIfAbsent(id, () => fotoAnuncio(widget.api, id));
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox.square(
                  dimension: 84,
                  child: FutureBuilder<Uint8List>(
                    future: foto,
                    builder: (_, s) => s.hasData
                        ? Image.memory(
                            s.data!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.broken_image_outlined),
                          )
                        : Icon(
                            s.hasError
                                ? Icons.broken_image_outlined
                                : Icons.photo_outlined,
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Disponíveis · ${a["quantidade"] ?? 1}   Vendidas · ${a["vendidas"] ?? 0}',
                    ),
                    Text(a['titulo'], style: AppTextStyles.sectionTitle),
                    const SizedBox(height: 6),
                    Text(
                      euros(
                        centimos(a['preco_final'].toString(), preco: true)!,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      estado,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: estado == 'Disponível'
                            ? const Color(0xff566340)
                            : estado == 'Em avaliação'
                            ? AppColors.accent
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (estado == 'Disponível' || estado == 'Em avaliação') ...[
            const Divider(height: 24),
            if (estado == 'Disponível')
              FilledButton(
                onPressed: ocupado ? null : () => vender(a),
                child: const Text('Marcar como vendida'),
              )
            else if (widget.api is LojaLocal)
              OutlinedButton(
                onPressed: ocupado ? null : () => vender(a, aprovar: true),
                child: const Text('Simular aprovação'),
              ),
            Wrap(
              spacing: 14,
              children: [
                OutlinedButton.icon(
                  onPressed: ocupado ? null : () => alterar(a, false),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Editar'),
                ),
                TextButton.icon(
                  onPressed: ocupado ? null : () => alterar(a, true),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remover'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
