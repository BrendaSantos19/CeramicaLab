import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../widgets/auth_background.dart' show WavePainter;

enum Destino { inicio, aprender, chat, comunidade, perfil }

class Navegacao extends StatefulWidget {
  final String nome;
  final VoidCallback sair;
  final bool aSair;
  final Widget catalogo;
  final Widget Function(VoidCallback onAprender)? inicio;
  final WidgetBuilder? perfil;
  const Navegacao({
    super.key,
    required this.nome,
    required this.sair,
    required this.aSair,
    required this.catalogo,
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
    if (widget.aSair || proximo == atual) return;
    setState(() {
      atual = proximo;
      if (proximo == Destino.aprender) abriuCatalogo = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: atual == Destino.inicio && !widget.aSair,
      onPopInvokedWithResult: (pop, result) {
        if (!pop) selecionar(Destino.inicio);
      },
      child: Scaffold(
        body: SafeArea(
          child: CustomPaint(
            painter: const WavePainter(),
            child: Column(
              children: [
                Cabecalho(atual: atual, selecionar: selecionar),
                Expanded(
                  child: IndexedStack(
                    index: atual.index,
                    children: [
                      widget.inicio?.call(() => selecionar(Destino.aprender)) ??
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
                                    child: const Text('Explorar aprendizagem'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      if (abriuCatalogo)
                        widget.catalogo
                      else
                        const SizedBox.shrink(),
                      const Center(child: Text('Chat em desenvolvimento')),
                      const Center(
                        child: Text('Comunidade em desenvolvimento'),
                      ),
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
                    ],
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
        item('Aprender', 'aprender', Destino.aprender),
        item('Chat', 'chat', Destino.chat),
        item('Comunidade', 'comunidade', Destino.comunidade),
        item('Loja', 'loja', null),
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
                  Image.asset(
                    'assets/icons/$icone.png',
                    width: 22,
                    height: 22,
                    color: cor,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    texto,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: ativo ? AppColors.primary : AppColors.textPrimary,
                      fontWeight: ativo ? FontWeight.bold : FontWeight.normal,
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
