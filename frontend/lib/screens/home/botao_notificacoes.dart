import 'package:material_ui/material_ui.dart';
import 'package:ceramica_lab/services/notificacoes_service.dart';

class BotaoNotificacoes extends StatefulWidget {
  final NotificacoesService servico;
  const BotaoNotificacoes({super.key, required this.servico});

  @override
  State<BotaoNotificacoes> createState() => _BotaoNotificacoesState();
}

class _BotaoNotificacoesState extends State<BotaoNotificacoes>
    with WidgetsBindingObserver {
  late Future<int> total;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    total = widget.servico.naoLidas();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void atualizar() {
    if (mounted) setState(() => total = widget.servico.naoLidas());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) atualizar();
  }

  Future<void> abrir() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: _ListaNotificacoes(servico: widget.servico),
      ),
    );
    atualizar();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<int>(
    future: total,
    builder: (context, estado) {
      final n = estado.data;
      final texto = n == null || n == 0
          ? 'Notificações'
          : 'Notificações · $n ${n == 1 ? "nova" : "novas"}';
      return ElevatedButton(
        onPressed: abrir,
        child: Text(texto, textAlign: TextAlign.center),
      );
    },
  );
}

class _ListaNotificacoes extends StatefulWidget {
  final NotificacoesService servico;
  const _ListaNotificacoes({required this.servico});

  @override
  State<_ListaNotificacoes> createState() => _ListaNotificacoesState();
}

class _ListaNotificacoesState extends State<_ListaNotificacoes> {
  late Future<PaginaNotificacoes> pedido = widget.servico.listar();
  int pagina = 1;
  bool ocupado = false;
  bool erroLeitura = false;

  void carregar(int numero) {
    setState(() {
      pagina = numero;
      erroLeitura = false;
      pedido = widget.servico.listar(pagina: numero);
    });
  }

  // Apenas estes dois comandos explícitos alteram o estado das notificações.
  Future<void> marcar([int? id]) async {
    if (ocupado) return;
    setState(() {
      ocupado = true;
      erroLeitura = false;
    });
    try {
      if (id == null) {
        await widget.servico.lerTodas();
      } else {
        await widget.servico.ler(id);
      }
      if (mounted) carregar(pagina);
    } catch (_) {
      if (mounted) setState(() => erroLeitura = true);
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: FutureBuilder<PaginaNotificacoes>(
      future: pedido,
      builder: (context, estado) {
        if (estado.connectionState != ConnectionState.done) {
          return const Center(
            heightFactor: 3,
            child: CircularProgressIndicator(),
          );
        }
        if (!estado.hasData) {
          return Center(
            child: TextButton(
              onPressed: () => carregar(pagina),
              child: const Text('Não foi possível carregar. Tentar novamente'),
            ),
          );
        }
        final dados = estado.requireData;
        return ListView(
          shrinkWrap: dados.itens.isEmpty,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            Text(
              'Notificações',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            if (dados.itens.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text('Sem notificações.'),
              )
            else
              TextButton(
                onPressed: ocupado ? null : () => marcar(),
                child: const Text('Marcar todas como lidas'),
              ),
            if (ocupado) const LinearProgressIndicator(),
            if (erroLeitura)
              const Text(
                'Não foi possível confirmar a leitura. Tenta novamente.',
              ),
            for (final item in dados.itens)
              ListTile(
                title: Text(
                  item.mensagem,
                  style: TextStyle(
                    fontWeight: item.lida ? FontWeight.normal : FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  '${item.data.day}/${item.data.month}/${item.data.year} · ${item.lida ? "Lida" : "Por ler"}',
                ),
                trailing: item.lida
                    ? null
                    : IconButton(
                        tooltip: 'Marcar como lida',
                        onPressed: ocupado ? null : () => marcar(item.id),
                        icon: const Icon(Icons.done),
                      ),
              ),
            if (dados.ultima > 1 || pagina > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'Anterior',
                    icon: const Icon(Icons.chevron_left),
                    onPressed: ocupado || pagina == 1
                        ? null
                        : () => carregar(pagina - 1),
                  ),
                  Text('$pagina / ${dados.ultima}'),
                  IconButton(
                    tooltip: 'Seguinte',
                    icon: const Icon(Icons.chevron_right),
                    onPressed: ocupado || pagina >= dados.ultima
                        ? null
                        : () => carregar(pagina + 1),
                  ),
                ],
              ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fechar'),
            ),
          ],
        );
      },
    ),
  );
}
