import '../../core/utils/texto_catalogo.dart';

class Guia {
  final String imagem;
  final String materiais;
  final List<String> passos;
  const Guia(this.imagem, this.materiais, this.passos);
  static Guia? procurar(String titulo) => todos[fotoModelo(titulo)];
  String get leitura => [
    'Materiais. $materiais',
    for (final (i, p) in passos.indexed) 'Passo ${i + 1}. $p',
  ].join(' ');
  static const inicio =
      'Amassa a cerâmica fria até ficar macia e sem fissuras.';
  static const secar =
      'Deixa secar num local arejado. Confirma o tempo indicado pelo fabricante antes de avançar.';
  static const fim =
      'Depois de a tinta secar, aplica o verniz adequado à peça.';
  static const base =
      'Cerâmica fria, estecas, pincel, água, tintas acrílicas e verniz.';
  static const todos = <String, Guia>{
    'missao_gato': Guia(
      'guia_gato',
      '$base Prepara também uma lixa fina e palitos.',
      [
        inicio,
        'Forma uma base oval para o corpo.',
        'Faz uma bola para a cabeça e une-a ao corpo.',
        'Alisa a união com um pincel húmido.',
        'Fixa duas orelhas triangulares.',
        'Modela as patas e marca os dedos com um palito.',
        'Faz uma cauda fina e curva-a para o lado.',
        'Reforça as junções com rolinhos finos de massa.',
        secar,
        'Alisa as imperfeições com lixa fina.',
        'Pinta os olhos, o focinho e os bigodes.',
        fim,
      ],
    ),
    'missao_rosa': Guia(
      'guia_rosa',
      '$base Usa um rolo, um boleador e tintas creme e verde.',
      [
        inicio,
        'Forma um cone pequeno para o centro.',
        'Achata pequenas bolas e envolve o cone.',
        'Sobrepõe as pétalas à volta do botão.',
        'Alterna pétalas ligeiramente maiores.',
        'Curva os bordos das pétalas exteriores para fora.',
        'Retira o excesso de massa da base com uma esteca.',
        'Reforça a base e as pétalas.',
        'Modela as folhas e marca as nervuras.',
        'Fixa as folhas à base da rosa.',
        secar,
        'Pinta a rosa de creme e as folhas de verde. $fim',
      ],
    ),
    'missao_raposa': Guia(
      'guia_raposa',
      '$base Usa lixa fina e tintas laranja, branca e castanha.',
      [
        inicio,
        'Modela uma gota arredondada para o corpo sentado.',
        'Forma a cabeça com bochechas salientes e focinho pequeno.',
        'Une a cabeça ao corpo.',
        'Fixa as duas orelhas triangulares.',
        'Modela as patas dianteiras e fixa-as à frente.',
        'Acrescenta as patas traseiras curvas nas laterais.',
        'Forma uma cauda volumosa com a ponta curva.',
        'Reforça as uniões das orelhas e da cauda.',
        secar,
        'Pinta o pelo laranja, o peito e a ponta da cauda de branco e as patas de castanho. Destaca os olhos.',
        fim,
      ],
    ),
    'missao_dragao': Guia(
      'guia_dragao',
      '$base Prepara lixa fina e tintas terracota e bege.',
      [
        inicio,
        'Forma uma gota alongada e curva a ponta da cauda.',
        'Modela a cabeça e o pescoço curvo.',
        'Une a cabeça ao corpo e alisa a ligação.',
        'Adiciona os chifres e as cristas.',
        'Modela as quatro patas e marca as garras.',
        'Forma duas asas e fixa-as no dorso.',
        'Acrescenta espinhos ao longo das costas e da cauda.',
        'Reforça a união das asas e da cauda.',
        secar,
        'Pinta os olhos e dá relevo às asas e escamas com sombras.',
        fim,
      ],
    ),
    'missao_coruja': Guia(
      'guia_coruja',
      '$base Prepara uma agulha de modelagem e lixa fina.',
      [
        inicio,
        'Forma uma base oval para o corpo e a cabeça.',
        'Define o peito e marca a zona dos olhos.',
        'Esculpe os contornos dos olhos e o bico.',
        'Fixa as asas nas laterais.',
        'Marca as penas do peito.',
        'Sobrepõe as penas compridas das asas e da cauda.',
        'Modela as garras à volta de um ramo de massa.',
        'Reforça as junções sem apagar as texturas.',
        secar,
        'Pinta em camadas de castanho, bege, branco e preto.',
        fim,
      ],
    ),
  };
}
