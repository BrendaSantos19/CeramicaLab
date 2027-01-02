import 'detalhe_produto.dart';
import 'meus_anuncios.dart';

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../services/atividade.dart';
import '../services/produtos.dart';
import '../navigation/navegacao.dart';
import 'vender_peca.dart';

class Loja extends StatefulWidget {
  const Loja({super.key, required this.carregar, this.elegiveis, this.sugerir})
    : servico = null;
  Loja.api(Atividade api, {super.key})
    : servico = api,
      carregar = (() => consultarLoja(api)),
      sugerir = api is LojaLocal
          ? null
          : ((id, m, p) => pedirPreco(api, id, m, p)),
      elegiveis = (() => pecasParaVenda(api));
  final Atividade? servico;
  final Sugerir? sugerir;
  final Future<List<OpcaoVenda>> Function()? elegiveis;
  final Future<List<PecaLoja>> Function() carregar;
  @override
  State<Loja> createState() => _LojaState();
}

class _LojaState extends State<Loja> {
  late Future<List<PecaLoja>> consulta = widget.carregar();

  Future<void> atualizar() async {
    setState(() {
      consulta = widget.carregar();
    });
    try {
      await consulta;
    } catch (_) {
      // O FutureBuilder apresenta a opção de repetir a consulta.
    }
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: LayoutBuilder(
        builder: (context, box) {
          final margem = box.maxWidth >= 600 ? 32.0 : 18.0;
          final largura = box.maxWidth - 2 * margem;
          final escala = MediaQuery.textScalerOf(context);
          final colunas = (largura / (escala.scale(14) * 8)).floor().clamp(
            1,
            3,
          );
          final espaco = box.maxWidth >= 600 ? 16.0 : 9.0;
          final larguraPeca = (largura - espaco * (colunas - 1)) / colunas;
          final alturaFoto = (larguraPeca * .87).clamp(90.0, 164.0);
          return RefreshIndicator(
            onRefresh: atualizar,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(margem, 24, margem, 14),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Loja', style: AppTextStyles.pageTitle),
                        const SizedBox(height: 6),
                        const Text(
                          'Peças feitas à mão pela comunidade',
                          style: AppTextStyles.body,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Peças à venda',
                          style: AppTextStyles.sectionTitle,
                        ),
                      ],
                    ),
                  ),
                ),
                FutureBuilder<List<PecaLoja>>(
                  future: consulta,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(28),
                          child: Center(
                            child: CircularProgressIndicator(
                              semanticsLabel: 'A carregar peças',
                            ),
                          ),
                        ),
                      );
                    }
                    final pecas = snapshot.data ?? [];
                    if (pecas.isEmpty) {
                      return SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: margem),
                          child: _Painel(
                            Column(
                              children: [
                                const SizedBox(height: 20),
                                Icon(
                                  snapshot.hasError
                                      ? Icons.cloud_off_outlined
                                      : Icons.storefront_outlined,
                                  color: AppColors.primary,
                                  size: 32,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  snapshot.hasError
                                      ? 'Não foi possível carregar a loja.'
                                      : 'Ainda não há peças à venda.',
                                  textAlign: TextAlign.center,
                                ),
                                TextButton(
                                  onPressed: atualizar,
                                  child: Text(
                                    snapshot.hasError
                                        ? 'Tentar novamente'
                                        : 'Atualizar',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }
                    return SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: margem),
                      sliver: SliverList.separated(
                        itemCount: (pecas.length + colunas - 1) ~/ colunas,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, linha) => IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var c = 0; c < colunas; c++) ...[
                                if (c > 0) SizedBox(width: espaco),
                                Expanded(
                                  child: linha * colunas + c < pecas.length
                                      ? _Cartao(
                                          pecas[linha * colunas + c],
                                          alturaFoto,
                                          widget.servico,
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(margem, 24, margem, 40),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.servico is LojaLocal)
                          const Text(
                            'Ensaio da Loja · dados temporários',
                            textAlign: TextAlign.center,
                          ),
                        if (widget.servico != null) ...[
                          OutlinedButton.icon(
                            icon: const Icon(Icons.inventory_2_outlined),
                            label: const Text('Os meus anúncios'),
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => MeusAnuncios(widget.servico!),
                                ),
                              );
                              if (mounted) await atualizar();
                            },
                          ),
                          const SizedBox(height: 18),
                        ],
                        Text(
                          'Venda a sua peça',
                          style: AppTextStyles.sectionTitle,
                        ),
                        const SizedBox(height: 10),
                        _Painel(
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Como funciona',
                                        style: AppTextStyles.sectionTitle
                                            .copyWith(fontSize: 16),
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Envie a sua peça para venda. Após aprovação, ficará visível na Loja e poderá alcançar novos admiradores.',
                                        style: AppTextStyles.description,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Image.asset(
                                  'assets/images/vitrine_loja.png',
                                  height: 100,
                                  width: 90,
                                  fit: BoxFit.contain,
                                  excludeFromSemantics: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: widget.elegiveis == null
                              ? null
                              : () {
                                  final navegar = PaginaInterna.doContexto(
                                    context,
                                  );
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => VenderPeca(
                                        carregar: widget.elegiveis!,
                                        sugerir: widget.sugerir,
                                        api: widget.servico,
                                        navegar: navegar,
                                      ),
                                    ),
                                  );
                                },
                          child: const Text('Submeter à venda'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class _Painel extends StatelessWidget {
  const _Painel(this.child);
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );
}

class _Cartao extends StatelessWidget {
  const _Cartao(this.peca, this.alturaFoto, this.api);
  final Atividade? api;
  final PecaLoja peca;
  final double alturaFoto;
  @override
  Widget build(BuildContext context) {
    final uri = peca.imagem;
    const ausente = Center(
      child: Icon(
        Icons.broken_image_outlined,
        color: AppColors.textSecondary,
        semanticLabel: 'Fotografia indisponível',
      ),
    );
    final foto = peca.local != null
        ? Image.memory(peca.local!, fit: BoxFit.contain)
        : uri == null
        ? ausente
        : uri.scheme == 'asset'
        ? Image.asset(uri.path, fit: BoxFit.contain)
        : Image.network(
            uri.toString(),
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => ausente,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _Painel(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 12),
              child: Column(
                children: [
                  SizedBox(
                    height: alturaFoto,
                    width: double.infinity,
                    child: foto,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    peca.titulo,
                    style: AppTextStyles.missionTitle.copyWith(height: 1.2),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (peca.descricao.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      peca.descricao,
                      style: AppTextStyles.sectionSubtitle.copyWith(
                        height: 1.2,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const Spacer(),
                  const SizedBox(height: 10),
                  Text(
                    peca.preco,
                    style: AppTextStyles.body.copyWith(
                      height: 1.2,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.secondary,
            padding: const EdgeInsets.symmetric(horizontal: 3),
            minimumSize: const Size(0, 38),
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => DetalheProduto(peca, api, foto),
            ),
          ),
          child: const Text('Comprar'),
        ),
      ],
    );
  }
}
