import 'package:material_ui/material_ui.dart';

import 'guias.dart';

class Ficha extends StatelessWidget {
  const Ficha(this.guia, {super.key, this.mostrarImagem = false});
  final bool mostrarImagem;
  final Guia guia;

  Widget get imagem => Image.asset(
    'assets/images/${guia.imagem}.jpeg',
    semanticLabel: 'Ficha ilustrada com doze passos',
    fit: BoxFit.contain,
  );
  void abrir(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Passo a passo'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Ficha'),
                Tab(text: 'Texto'),
              ],
            ),
          ),
          body: SafeArea(
            child: TabBarView(
              physics: const NeverScrollableScrollPhysics(),
              children: [
                InteractiveViewer(maxScale: 8, child: Center(child: imagem)),
                ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Text(
                      'Materiais',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      guia.materiais,
                      style: const TextStyle(height: 1.5, fontSize: 16),
                    ),
                    for (final (i, p) in guia.passos.indexed)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          '${i + 1}. $p',
                          style: const TextStyle(height: 1.5, fontSize: 16),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (mostrarImagem)
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: InkWell(onTap: () => abrir(context), child: imagem),
          ),
        ),
      const SizedBox(height: 10),
      SizedBox(
        height: 48,
        child: FilledButton.icon(
          onPressed: () => abrir(context),
          icon: const Icon(Icons.zoom_in),
          label: const Text('Ampliar ficha'),
        ),
      ),
      const SizedBox(height: 10),
    ],
  );
}
