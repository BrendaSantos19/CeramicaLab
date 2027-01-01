import 'package:material_ui/material_ui.dart';

import '../../navigation/navegacao.dart';

import '../../services/atividade.dart';
import '../../services/auth_service.dart';
import '../../services/catalogo.dart';

import '../../core/theme/app_text_styles.dart';
import '../../core/utils/texto_catalogo.dart';
import 'cartao_missao.dart';
import '../learning/guias.dart';
import '../learning/missao.dart';

class Continuar extends StatefulWidget {
  const Continuar({
    super.key,
    required this.auth,
    required this.conta,
    required this.atualizar,
  });
  final AuthService auth;
  final int conta;
  final VoidCallback atualizar;
  @override
  State<Continuar> createState() => _ContinuarState();
}

class _ContinuarState extends State<Continuar> {
  late final api = Atividade(widget.auth);
  late Future<List<Dados>> carga = api.pendentes(widget.conta);
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Dados>>(
    future: carga,
    builder: (context, s) {
      if (s.hasError) {
        return TextButton(
          onPressed: () => setState(() => carga = api.pendentes(widget.conta)),
          child: const Text('Tentar carregar missões em curso'),
        );
      }
      if (!s.hasData || s.data!.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Continuar missão', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 8),
          for (final item in s.data!) cartao(item),
          const SizedBox(height: 20),
        ],
      );
    },
  );
  Widget cartao(Dados item) {
    final titulo = textoCatalogo(item['titulo']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: CartaoMissao(
        titulo: titulo,
        subtitulo: "Etapa ${item['passo']} de 3 · Em curso",
        onAbrir: () async {
          final navegar = PaginaInterna.doContexto(context);
          await Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => Missao(
                navegar: navegar,
                api: api,
                modelo: item['id'],
                titulo: titulo,
                guia: Guia.procurar(titulo),
                concluida: () {},
              ),
            ),
          );
          if (mounted) widget.atualizar();
        },
      ),
    );
  }
}
