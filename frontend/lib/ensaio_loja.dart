import 'core/theme/app_colors.dart';

import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'navigation/navegacao.dart';
import 'screens/loja.dart';
import 'services/produtos.dart';

Future<List<PecaLoja>> exemplosLoja() async => [
  PecaLoja(
    'Vaso orgânico',
    'Feito à mão',
    '20 €',
    Uri.parse('asset:assets/images/loja_vaso.png'),
  ),
  PecaLoja(
    'Prato floral',
    'Pintura manual',
    '10 €',
    Uri.parse('asset:assets/images/loja_prato.png'),
  ),
  PecaLoja(
    'Gatinho',
    'Edição autoral',
    '6 €',
    Uri.parse('asset:assets/images/loja_gato.png'),
  ),
];

Future<List<OpcaoVenda>> exemplosVenda() async => [
  (id: 1, titulo: 'Gatinho Sentado'),
  (id: 2, titulo: 'Rosa Decorativa'),
];

Future<Sugestao> simularPreco(int id, int materiais, int portes) async => (
  preco: materiais + portes + 950,
  motivo: 'Exemplo local com uma margem fictícia de 9,50 €. Sem chamada à IA.',
  simulada: true,
);

void main() => runApp(ensaioLoja());
Widget ensaioLoja() => MaterialApp(
  theme: AppTheme.lightTheme,
  debugShowCheckedModeBanner: false,
  home: Scaffold(
    backgroundColor: AppColors.wave,
    body: SafeArea(
      child: Column(
        children: [
          Cabecalho(atual: Destino.loja, selecionar: (_) {}),
          const Expanded(
            child: ClipPath(
              clipper: OndasConteudo(),
              child: ColoredBox(
                color: AppColors.background,
                child: Loja(
                  carregar: exemplosLoja,
                  elegiveis: exemplosVenda,
                  sugerir: simularPreco,
                ),
              ),
            ),
          ),
          BarraInferior(atual: Destino.loja, selecionar: (_) {}),
        ],
      ),
    ),
  ),
);
