import 'package:material_ui/material_ui.dart';

import '../../navigation/navegacao.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/texto_catalogo.dart';
import '../../services/catalogo.dart';
import '../../services/inicio_service.dart';
import '../../widgets/capa_modelo.dart';

import '../../services/atividade.dart';
import 'guias.dart';
import 'leitura.dart';
import 'ficha.dart';
import 'missao.dart';

class DetalheAula extends StatefulWidget {
  final Atividade? api;
  final VoidCallback? concluida;
  final Dados modelo;
  final VoidCallback voltar;

  const DetalheAula({
    super.key,
    this.api,
    this.concluida,
    required this.modelo,
    required this.voltar,
  });

  @override
  State<DetalheAula> createState() => _DetalheAulaState();
}

class _DetalheAulaState extends State<DetalheAula> {
  final voz = GlobalKey<EstadoLeitura>();
  @override
  Widget build(BuildContext context) {
    final modelo = widget.modelo,
        api = widget.api,
        voltar = widget.voltar,
        concluida = widget.concluida;
    final titulo = textoCatalogo(modelo['titulo']);
    final descricao = textoCatalogo(modelo['descricao']);

    final nivel = NivelInicio.ler(modelo['nivel']['nome']).titulo;

    final pontos = modelo['pontuacao_maxima'];
    final foto = fotoModelo(titulo);
    final guia = Guia.procurar(titulo);
    final id = modelo['id'];

    final tablet = MediaQuery.sizeOf(context).shortestSide >= 600;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 610),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: voltar,
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Voltar'),
                ),
              ),

              Text(
                titulo,
                style: AppTextStyles.pageTitle.copyWith(
                  fontSize: tablet ? 32 : 25,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$nivel · Até $pontos pontos',
                style: AppTextStyles.body.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: tablet ? 16 : 13,
                ),
              ),
              const SizedBox(height: 10),
              Text(descricao, style: AppTextStyles.body),
              if (guia != null)
                const Text(
                  'Segue o passo a passo e envia uma fotografia da tua peça em cada etapa.',
                ),
              const SizedBox(height: 16),
              Leitura(
                '$titulo. $nivel. Até $pontos pontos. $descricao. ${guia?.leitura ?? ""}',
                key: voz,
              ),
              const SizedBox(height: 12),
              if (guia != null)
                Ficha(guia, mostrarImagem: true)
              else
                Center(
                  child: SizedBox.square(
                    dimension: tablet ? 260 : 180,
                    child: CapaModelo(foto),
                  ),
                ),
              const SizedBox(height: 10),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(0, 48),
                ),
                onPressed: api == null || id is! int
                    ? null
                    : () async {
                        await voz.currentState?.parar();
                        if (!context.mounted) return;
                        final navegar = PaginaInterna.doContexto(context);
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => Missao(
                              navegar: navegar,
                              api: api,
                              modelo: id,
                              titulo: titulo,
                              guia: guia,
                              concluida: () {},
                            ),
                          ),
                        );
                        if (context.mounted) concluida?.call();
                      },
                child: const Text('Começar missão'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
