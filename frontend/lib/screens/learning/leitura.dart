import 'package:material_ui/material_ui.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../core/theme/app_colors.dart';

Map<String, String>? melhorVoz(Iterable vozes) {
  const pesos = {
    'very high': 5,
    'premium': 5,
    'enhanced': 4,
    'high': 4,
    'normal': 3,
    'low': 2,
    'very low': 1,
  };
  int maior = -1;
  Map<String, String>? melhor;
  for (final v in vozes.whereType<Map>()) {
    final nome = v['name'], local = v['locale'];
    if (nome is! String ||
        local is! String ||
        ['1', 'true'].contains(v['network_required'].toString())) {
      continue;
    }
    final idioma = local.replaceAll('_', '-').toLowerCase();
    if (!['pt-pt', 'pt-br'].contains(idioma)) continue;
    final pontos =
        (idioma == 'pt-pt' ? 10 : 0) +
        (pesos[v['quality'].toString().toLowerCase()] ?? 0);
    if (pontos > maior) {
      maior = pontos;
      melhor = {
        'name': nome,
        'locale': local,
        if (v['identifier'] is String) 'identifier': v['identifier'],
      };
    }
  }
  return melhor;
}

class Leitura extends StatefulWidget {
  const Leitura(this.texto, {super.key, this.motor});
  final String texto;
  final FlutterTts? motor;
  @override
  State<Leitura> createState() => EstadoLeitura();
}

class EstadoLeitura extends State<Leitura> with WidgetsBindingObserver {
  FlutterTts? voz;
  bool ativa = false, parando = false, pausa = false;
  int sessao = 0, posicao = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(Leitura oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.texto != widget.texto) {
      parar();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && ativa) parar(pausar: true);
  }

  Future<void> parar({bool pausar = false}) async {
    final id = ++sessao;
    if (!pausar) posicao = 0;
    if (mounted) {
      setState(() {
        ativa = false;
        pausa = pausar;
        parando = true;
      });
    }
    try {
      await voz?.stop();
    } catch (_) {
    } finally {
      if (mounted && id == sessao) setState(() => parando = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    sessao++;
    if (ativa) voz?.stop().catchError((_) => 0);
    super.dispose();
  }

  Future<void> ouvir() async {
    if (ativa) {
      await parar(pausar: true);
      return;
    }
    final atual = ++sessao;
    bool valido() => mounted && atual == sessao;
    setState(() {
      ativa = true;
      pausa = false;
    });
    try {
      final t = voz ??= widget.motor ?? FlutterTts();
      await t.awaitSpeakCompletion(true);
      if (!valido()) return;
      Map<String, String>? escolha;
      try {
        escolha = melhorVoz(await t.getVoices as List);
      } catch (_) {}
      if (!valido()) return;
      final idioma = escolha?['locale'] ?? 'pt-PT';
      if (await t.setLanguage(idioma) == 0) {
        if (!valido()) return;
        if (await t.setLanguage('pt-BR') == 0) throw StateError('Idioma');
      } else if (escolha != null && valido()) {
        try {
          await t.setVoice(escolha);
        } catch (_) {}
      }
      if (!valido()) return;
      await t.setSpeechRate(0.46);
      final texto = widget.texto;
      // Cada frase é também um ponto de retoma para motores sem eventos de palavra.
      while (valido() && posicao < texto.length) {
        final base = posicao;
        final resto = texto.substring(base);
        final limite =
            RegExp(r'[.!?]\s+(?!\d)').firstMatch(resto)?.end ?? resto.length;
        final frase = resto.substring(0, limite).trimRight();
        if (frase.isEmpty) {
          posicao += limite;
          continue;
        }
        t.setProgressHandler((lido, inicio, fim, palavra) {
          if (valido() &&
              lido == frase &&
              inicio >= 0 &&
              inicio < frase.length) {
            posicao = base + inicio;
          }
        });
        if (await t.speak(frase) == 0 && valido()) throw StateError('Voz');
        if (!valido()) return;
        posicao = base + limite;
      }
      if (valido()) posicao = 0;
    } catch (_) {
      if (mounted && valido()) {
        pausa = posicao > 0;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível ler. Verifica a voz em português no dispositivo.',
            ),
          ),
        );
      }
    } finally {
      if (valido()) setState(() => ativa = false);
    }
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            backgroundColor: AppColors.surface,
            side: BorderSide.none,
            minimumSize: const Size(0, 46),
            foregroundColor: AppColors.primary,
          ),
          onPressed: parando ? null : ouvir,
          icon: Icon(
            ativa
                ? Icons.pause
                : pausa
                ? Icons.play_arrow
                : Icons.volume_up_outlined,
          ),
          label: Text(
            ativa
                ? 'Pausar áudio'
                : pausa
                ? 'Retomar áudio'
                : 'Ouvir áudio',
          ),
        ),
      ),
      if (ativa || pausa)
        IconButton(
          tooltip: 'Parar áudio',
          onPressed: parando ? null : () => parar(),
          icon: const Icon(Icons.stop_circle_outlined),
        ),
    ],
  );
}
