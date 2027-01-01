import 'package:flutter/foundation.dart' show listEquals, Uint8List;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import 'core/theme/app_theme.dart';
import 'screens/learning/feedback_fotografia.dart';

void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    home: const Ensaio(),
  ),
);

class Ensaio extends StatefulWidget {
  const Ensaio({super.key, this.selecionar});
  final Future<Uint8List?> Function()? selecionar;
  @override
  State<Ensaio> createState() => _EnsaioState();
}

class _EnsaioState extends State<Ensaio> {
  Uint8List? principal, lateral;
  bool ocupado = false;
  String? erro;
  String estado = 'fotografia_adicional';

  Future<Uint8List?> galeria() async {
    final ficheiro = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1500,
      maxHeight: 1500,
      imageQuality: 82,
      requestFullMetadata: false,
    );
    return ficheiro?.readAsBytes();
  }

  Future<void> escolher() async {
    if (ocupado) return;
    final adicionar = estado == 'fotografia_adicional';
    setState(() {
      ocupado = true;
      erro = null;
    });
    try {
      final bytes = await (widget.selecionar ?? galeria)();
      if (bytes == null || !mounted) return;
      if (bytes.isEmpty || bytes.length > 2097152) {
        erro = 'Escolhe uma imagem até 2 MB.';
        return;
      }
      if (adicionar) {
        final primeira =
            principal ??
            (await rootBundle.load('assets/images/missao_gato.png')).buffer
                .asUint8List();
        if (!mounted) return;
        if (listEquals(primeira, bytes)) {
          erro = 'Escolhe uma fotografia diferente.';
          return;
        }
        lateral = bytes;
      } else {
        principal = bytes;
        lateral = null;
      }
      estado = 'avaliada';
    } catch (_) {
      erro = 'Não foi possível abrir a imagem.';
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = switch (estado) {
      'fotografia_adicional' => (
        'A frente vê-se bem.',
        'Mostra a união da cauda com o corpo, de lado.',
      ),
      'nova_fotografia' => (
        'A imagem ficou desfocada.',
        'Foca a peça inteira com mais luz.',
      ),
      'modelo_incorreto' => (
        'O modelo selecionado é o Gatinho Sentado.',
        'Confirma que escolheste a fotografia certa.',
      ),
      _ => (
        'Ensaio concluído. Nenhuma imagem foi enviada.',
        'Escolhe outro cenário para repetir.',
      ),
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Ensaio local')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Text(
                  'Gatinho Sentado',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Respostas simuladas · Fotografias apenas neste dispositivo',
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final item in const {
                      'nova_fotografia': 'Substituir',
                      'fotografia_adicional': 'Adicionar',
                      'modelo_incorreto': 'Modelo incorreto',
                    }.entries)
                      ChoiceChip(
                        label: Text(item.value),
                        selected: estado == item.key,
                        onSelected: ocupado
                            ? null
                            : (_) => setState(() {
                                estado = item.key;
                                principal = null;
                                lateral = null;
                                erro = null;
                              }),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Fotografia principal'),
                if (principal == null)
                  Image.asset('assets/images/missao_gato.png', height: 160)
                else
                  Image.memory(principal!, height: 160),
                if (lateral != null) ...[
                  const Text('Vista adicional'),
                  Image.memory(lateral!, height: 160),
                ],
                const SizedBox(height: 16),
                if (erro != null) Text(erro!),
                FeedbackFotografia(
                  estado: estado,
                  feedback: textos.$1,
                  melhoria: textos.$2,
                  escolher: ocupado ? null : escolher,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
