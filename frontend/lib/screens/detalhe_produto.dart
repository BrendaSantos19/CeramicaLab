import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/atividade.dart';
import '../services/auth_service.dart';
import '../services/produtos.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

class DetalheProduto extends StatefulWidget {
  const DetalheProduto(this.peca, this.api, this.foto, {super.key});
  final PecaLoja peca;
  final Atividade? api;
  final Widget foto;
  @override
  State<DetalheProduto> createState() => _DetalheProdutoState();
}

class _DetalheProdutoState extends State<DetalheProduto> {
  bool ocupado = false;
  String? aviso;
  final teste = TextEditingController();
  bool get ensaio => widget.api == null || widget.api is LojaLocal;
  String get mensagem =>
      'Olá! Vi a peça «${widget.peca.titulo}» por ${widget.peca.preco} no Cerâmica Lab. Ainda está disponível?';
  @override
  void dispose() {
    teste.dispose();
    super.dispose();
  }

  Future<void> abrir() async {
    if (ocupado) return;
    setState(() {
      ocupado = true;
      aviso = null;
    });
    try {
      final numero = ensaio
          ? teste.text.trim()
          : (await widget.api!.pedir(
                  '/produtos/${widget.peca.id}/contacto',
                ))[widget.peca.email ? 'email_contacto' : 'whatsapp']
                as String?;
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final email = ensaio ? emailValido(numero ?? '') : widget.peca.email;
      if (numero == null ||
          !(email ? emailValido(numero) : numeroValido(numero))) {
        aviso = ensaio
            ? 'Indica um email ou número válido. Para +351 usa nove dígitos.'
            : 'O vendedor não disponibilizou um contacto.';
        return;
      }
      if (!await launchUrl(
        email ? linkEmail(numero, mensagem) : linkWhatsApp(numero, mensagem),
        mode: LaunchMode.externalApplication,
      )) {
        aviso = 'Não foi possível abrir a aplicação de contacto.';
      }
    } on AuthException catch (e) {
      aviso = switch (e.statusCode) {
        403 => 'Não podes comprar a tua própria peça.',
        404 => 'A peça já não está disponível.',
        429 => 'Aguarda um minuto antes de voltar a tentar.',
        _ => 'Não foi possível consultar o contacto. Verifica a sessão.',
      };
    } catch (_) {
      aviso = 'Verifica a ligação e tenta novamente.';
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.peca;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Detalhe da peça')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: 260, child: widget.foto),
                      TextButton.icon(
                        icon: const Icon(Icons.zoom_in),
                        label: const Text('Ampliar fotografia'),
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (ctx) => Dialog.fullscreen(
                            child: SafeArea(
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: CloseButton(
                                      onPressed: () => Navigator.pop(ctx),
                                    ),
                                  ),
                                  Expanded(
                                    child: InteractiveViewer(
                                      maxScale: 5,
                                      child: Center(
                                        child: SizedBox(
                                          width: p.imagem?.scheme == 'asset'
                                              ? 320
                                              : double.infinity,
                                          height: p.imagem?.scheme == 'asset'
                                              ? 420
                                              : double.infinity,
                                          child: widget.foto,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(p.titulo, style: AppTextStyles.sectionTitle),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(
                            Icons.person_outline,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text('Vendedor · ${p.vendedor}')),
                        ],
                      ),
                      if (p.descricao.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(p.descricao),
                      ],
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 18,
                          runSpacing: 12,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.preco,
                                  style: AppTextStyles.sectionTitle,
                                ),
                                const Text(
                                  'Por unidade, com portes',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                            Text(
                              p.quantidade == 1
                                  ? '1 unidade disponível'
                                  : '${p.quantidade} unidades disponíveis',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('Mensagem ao vendedor', style: AppTextStyles.sectionTitle),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(mensagem),
                ),
                const SizedBox(height: 14),
                if (ensaio) ...[
                  const Text('Ensaio · usa o teu email ou WhatsApp.'),
                  const SizedBox(height: 12),
                  TextField(
                    controller: teste,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email ou WhatsApp de teste',
                      hintText: '+351…',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                FilledButton.icon(
                  onPressed: ocupado ? null : abrir,
                  icon: const Icon(Icons.open_in_new),
                  label: Text(
                    ocupado
                        ? 'A consultar…'
                        : ensaio
                        ? 'Abrir contacto'
                        : p.email
                        ? 'Abrir email'
                        : 'Abrir WhatsApp',
                  ),
                ),
                if (aviso != null) Text(aviso!),
                const SizedBox(height: 10),
                const Text(
                  'A mensagem só é enviada se confirmares na aplicação externa. Combina a entrega e o pagamento diretamente com o vendedor.',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
