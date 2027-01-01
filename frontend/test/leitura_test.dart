import 'dart:async';

import 'package:ceramica_lab/screens/learning/leitura.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class Voz extends FlutterTts {
  final frases = <String>[];
  Completer<int>? espera;
  @override
  Future<int> awaitSpeakCompletion(bool awaitCompletion) async => 1;
  @override
  Future<List> get getVoices async => [];
  @override
  Future<int> setLanguage(String language) async => 1;
  @override
  Future<int> setSpeechRate(double rate) async => 1;
  @override
  Future<int> speak(String text, {bool focus = false}) {
    frases.add(text);
    espera = Completer<int>();
    return espera!.future;
  }

  @override
  Future<int> stop() async {
    if (espera != null && !espera!.isCompleted) espera!.complete(0);
    return 1;
  }
}

void main() {
  test('Prefere a voz portuguesa local de melhor qualidade', () {
    expect(
      melhorVoz([
        {
          'name': 'remota',
          'locale': 'pt-PT',
          'network_required': '1',
          'quality': 'very high',
        },
        {'name': 'normal', 'locale': 'pt-PT', 'quality': 'normal'},
        {'name': 'melhor', 'locale': 'pt_PT', 'quality': 'high'},
        {'name': 'outra', 'locale': 'pt-BR', 'quality': 'very high'},
      ])?['name'],
      'melhor',
    );
  });
  testWidgets('Pausa na palavra, retoma e permite voltar ao início', (t) async {
    final voz = Voz();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Leitura('Une as patas. Pinta a peça.', motor: voz),
        ),
      ),
    );
    Future<void> tocar(String nome) async {
      await t.tap(find.text(nome));
      await t.pumpAndSettle();
    }

    await tocar('Ouvir áudio');
    voz.progressHandler!('Une as patas.', 7, 12, 'patas');
    await tocar('Pausar áudio');
    await tocar('Retomar áudio');
    expect(voz.frases.last, 'patas.');
    voz.espera!.complete(1);
    await t.pumpAndSettle();
    expect(voz.frases.last, 'Pinta a peça.');
    await tocar('Pausar áudio');
    await tocar('Retomar áudio');
    expect(voz.frases.last, 'Pinta a peça.');
    await t.tap(find.byTooltip('Parar áudio'));
    await t.pumpAndSettle();
    await tocar('Ouvir áudio');
    expect(voz.frases.last, 'Une as patas.');
  });
}
