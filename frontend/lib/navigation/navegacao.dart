import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

enum Destino { inicio, aprender, chat, comunidade, loja, perfil }

class Navegacao extends StatefulWidget {
  final String nome;
  final VoidCallback sair;
  final bool aSair;
  final Widget catalogo;
  final Widget? comunidade;
  final Widget? loja;
  final Widget? chat;
  final Widget? detalhe;
  final VoidCallback? fecharDetalhe;
  final Widget Function(VoidCallback onAprender)? inicio;
  final WidgetBuilder? perfil;
  const Navegacao({
    super.key,
    required this.nome,
    required this.sair,
    required this.aSair,
    required this.catalogo,
    this.comunidade,
    this.loja,
    this.chat,
    this.detalhe,
    this.fecharDetalhe,
    this.inicio,
    this.perfil,
  });
  @override
  State<Navegacao> createState() => _NavegacaoState();
}

class _NavegacaoState extends State<Navegacao> {
  Destino atual = Destino.inicio;
  bool abriuCatalogo = false;

  void selecionar(Destino proximo) {
    if (widget.aSair) return;
    if (widget.detalhe != null) widget.fecharDetalhe?.call();
    if (proximo == atual) return;
    setState(() {
      atual = proximo;
      if (proximo == Destino.aprender) abriuCatalogo = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop:
          widget.detalhe == null && atual == Destino.inicio && !widget.aSair,
      onPopInvokedWithResult: (pop, result) {
        if (pop) return;
        if (widget.detalhe != null) {
          widget.fecharDetalhe?.call();
        } else {
          selecionar(Destino.inicio);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: ColoredBox(
            color: AppColors.wave,
            child: Column(
              children: [
                Cabecalho(atual: atual, selecionar: selecionar),
                Expanded(
                  child: ClipPath(
                    clipper: const OndasConteudo(),
                    child: ColoredBox(
                      color: AppColors.background,
                      child: IndexedStack(
                        index: widget.detalhe == null
                            ? atual.index
                            : Destino.values.length,
                        children: [
                          widget.inicio?.call(
                                () => selecionar(Destino.aprender),
                              ) ??
                              Center(
                                child: SingleChildScrollView(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        widget.nome,
                                        style: AppTextStyles.pageTitle,
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 16),
                                      ElevatedButton(
                                        onPressed: () =>
                                            selecionar(Destino.aprender),
                                        child: const Text(
                                          'Explorar aprendizagem',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          if (abriuCatalogo)
                            widget.catalogo
                          else
                            const SizedBox.shrink(),
                          if (atual == Destino.chat && widget.chat != null)
                            widget.chat!
                          else
                            const Center(
                              child: Text('Chat em desenvolvimento'),
                            ),
                          if (atual == Destino.comunidade &&
                              widget.comunidade != null)
                            widget.comunidade!
                          else
                            const Center(
                              child: Text('Comunidade em desenvolvimento'),
                            ),
                          if (atual == Destino.loja && widget.loja != null)
                            widget.loja!
                          else
                            const SizedBox.shrink(),
                          if (atual == Destino.perfil && widget.perfil != null)
                            widget.perfil!(context)
                          else
                            Center(
                              child: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      widget.nome,
                                      style: AppTextStyles.pageTitle,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 16),
                                    if (widget.aSair)
                                      const CircularProgressIndicator()
                                    else
                                      OutlinedButton.icon(
                                        onPressed: widget.sair,
                                        icon: const Icon(Icons.logout),
                                        label: const Text('Terminar sessão'),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          if (widget.detalhe != null) widget.detalhe!,
                        ],
                      ),
                    ),
                  ),
                ),
                BarraInferior(atual: atual, selecionar: selecionar),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PaginaInterna extends StatelessWidget {
  const PaginaInterna({
    super.key,
    required this.destino,
    required this.navegar,
    required this.titulo,
    required this.ocupado,
    required this.child,
  });
  final Destino destino;
  final ValueChanged<Destino>? navegar;
  final String titulo;
  final bool ocupado;
  final Widget child;
  static ValueChanged<Destino>? doContexto(BuildContext context) =>
      context.findAncestorStateOfType<_NavegacaoState>()?.selecionar;
  @override
  Widget build(BuildContext context) {
    void mudar(Destino proximo) {
      if (ocupado) return;
      Navigator.pop(context);
      navegar?.call(proximo);
    }

    if (navegar == null) {
      return Scaffold(
        appBar: AppBar(title: Text(titulo)),
        body: child,
      );
    }
    return Scaffold(
      backgroundColor: AppColors.wave,
      body: SafeArea(
        child: Column(
          children: [
            if (MediaQuery.viewInsetsOf(context).bottom == 0)
              Cabecalho(atual: destino, selecionar: mudar),
            Expanded(
              // Preserva o foco quando o teclado oculta as barras.
              key: const ValueKey('conteudoPaginaInterna'),
              child: ClipPath(
                clipper: const OndasConteudo(),
                child: ColoredBox(
                  color: AppColors.background,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Column(
                        children: [
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              IconButton(
                                onPressed: ocupado
                                    ? null
                                    : () => Navigator.pop(context),
                                icon: const Icon(Icons.arrow_back),
                                tooltip: 'Voltar',
                              ),
                              Expanded(
                                child: Text(
                                  titulo,
                                  style: AppTextStyles.pageTitle.copyWith(
                                    fontSize: 24,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          Expanded(child: child),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (MediaQuery.viewInsetsOf(context).bottom == 0)
              BarraInferior(atual: destino, selecionar: mudar),
          ],
        ),
      ),
    );
  }
}

class Cabecalho extends StatelessWidget {
  final Destino atual;
  final ValueChanged<Destino> selecionar;
  const Cabecalho({super.key, required this.atual, required this.selecionar});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Tooltip(
            message: 'Início',
            child: TextButton(
              onPressed: () => selecionar(Destino.inicio),
              child: const Text('Cerâmica\nLab', style: AppTextStyles.logo),
            ),
          ),
        ),
        Flexible(
          child: Semantics(
            selected: atual == Destino.perfil,
            child: TextButton(
              onPressed: () => selecionar(Destino.perfil),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Flexible(
                    child: Text(
                      'Meu perfil',
                      style: TextStyle(fontSize: 12, color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary),
                    ),
                    child: Image.asset(
                      'assets/icons/perfil.png',
                      width: 16,
                      color: AppColors.primary,
                      excludeFromSemantics: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class BarraInferior extends StatelessWidget {
  final Destino atual;
  final ValueChanged<Destino> selecionar;
  const BarraInferior({
    super.key,
    required this.atual,
    required this.selecionar,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 22, 6, 10),
    child: Row(
      children: [
        item('Início', 'inicio', Destino.inicio),
        item('Aprender', 'aprender', Destino.aprender),
        item('Chat', 'chat', Destino.chat),
        item('Comunidade', 'comunidade', Destino.comunidade),
        item('Loja', 'loja', Destino.loja),
      ],
    ),
  );

  Widget item(String texto, String icone, Destino? destino) {
    final ativo = destino == atual;
    final cor = ativo ? AppColors.primary : const Color(0xff878b72);
    return Expanded(
      child: Semantics(
        button: true,
        selected: ativo,
        enabled: destino != null,
        child: Opacity(
          opacity: destino == null ? 0.48 : 1,
          child: InkWell(
            onTap: destino == null ? null : () => selecionar(destino),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (destino == Destino.inicio)
                    Icon(Icons.home_outlined, size: 22, color: cor)
                  else
                    Image.asset(
                      'assets/icons/$icone.png',
                      width: 22,
                      height: 22,
                      color: cor,
                      excludeFromSemantics: true,
                    ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      texto,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: ativo
                            ? AppColors.primary
                            : AppColors.textPrimary,
                        fontWeight: ativo ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// As duas curvas são o próprio limite do conteúdo, incluindo durante o scroll.
class OndasConteudo extends CustomClipper<Path> {
  const OndasConteudo();
  @override
  Path getClip(Size size) {
    final w = size.width / 390;
    final h = size.height;
    final k = (h / 48).clamp(0.0, 1.0);
    return Path()
      ..moveTo(0, 7 * k)
      ..cubicTo(19 * w, 0, 35 * w, 0, 56 * w, 5 * k)
      ..cubicTo(87 * w, 12 * k, 132 * w, 19 * k, 176 * w, 10 * k)
      ..cubicTo(213 * w, 1 * k, 232 * w, 1 * k, 279 * w, 8 * k)
      ..cubicTo(321 * w, 14 * k, 351 * w, 13 * k, 390 * w, 7 * k)
      ..lineTo(size.width, h - 11 * k)
      ..cubicTo(372 * w, h - 14 * k, 355 * w, h - 14 * k, 333 * w, h - 10 * k)
      ..cubicTo(300 * w, h - 5 * k, 264 * w, h + 1 * k, 221 * w, h - 6 * k)
      ..cubicTo(180 * w, h - 14 * k, 152 * w, h - 15 * k, 109 * w, h - 9 * k)
      ..cubicTo(70 * w, h - 3 * k, 38 * w, h - 4 * k, 0, h - 8 * k)
      ..close();
  }

  @override
  bool shouldReclip(OndasConteudo oldClipper) => false;
}
