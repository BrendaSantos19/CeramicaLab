import 'dart:ui' as ui;

import 'recortar_foto.dart';
import '../../core/theme/app_text_styles.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/auth_service.dart';
import '../../services/perfil_service.dart';
import '../../core/theme/app_colors.dart';

extension FotoPerfil on PerfilService {
  Future<int> enviarFoto(Uint8List bytes) async {
    final uri = Uri.parse('${auth.base}/uploads');
    if (uri.scheme != 'https' &&
        !(uri.scheme == 'http' &&
            const ['localhost', '127.0.0.1', '10.0.2.2'].contains(uri.host))) {
      throw StateError('HTTPS');
    }
    final token = await AuthService.store.read(key: auth.chave);
    if (token == null || token.isEmpty) throw const AuthException(401);
    final pedido = http.MultipartRequest('POST', uri)
      ..followRedirects = false
      ..headers.addAll({
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      })
      ..fields['tipo_upload'] = 'perfil'
      ..files.add(
        http.MultipartFile.fromBytes('imagem', bytes, filename: 'perfil.png'),
      );
    final cliente = http.Client();
    try {
      final resposta = await cliente
          .send(pedido)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 45));
      if (resposta.statusCode != 201) throw AuthException(resposta.statusCode);
      final id = jsonDecode(utf8.decode(resposta.bodyBytes))['data']['id'];
      if (id is! int || id < 1) throw const FormatException();
      return id;
    } finally {
      cliente.close();
    }
  }
}

class EditarPerfil extends StatefulWidget {
  const EditarPerfil({
    super.key,
    this.atual,
    this.aoGuardar,
    required this.perfil,
    required this.servico,
  });
  final Perfil perfil;
  final Future<Uint8List?>? atual;
  final void Function(String, int?, Uint8List?)? aoGuardar;
  final PerfilService servico;
  @override
  State<EditarPerfil> createState() => _EditarPerfilState();
}

class _EditarPerfilState extends State<EditarPerfil> {
  late final nome = TextEditingController(text: widget.perfil.nome);
  Uint8List? foto;
  int? upload;
  bool ocupado = false;
  String? erro;
  @override
  void dispose() {
    nome.dispose();
    super.dispose();
  }

  Future<void> escolher() async {
    setState(() {
      ocupado = true;
      erro = null;
    });
    try {
      final ficheiro = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 84,
        requestFullMetadata: false,
      );
      if (ficheiro == null) return;
      final codec = await ui.instantiateImageCodec(
        await ficheiro.readAsBytes(),
        targetWidth: 1600,
        allowUpscaling: false,
      );
      final imagem = (await codec.getNextFrame()).image;
      codec.dispose();
      if (!mounted) {
        imagem.dispose();
        return;
      }
      final rota = MaterialPageRoute<Uint8List>(
        builder: (_) => RecortarFoto(imagem: imagem),
      );
      final recorte = await Navigator.push<Uint8List>(context, rota);
      rota.completed.then((_) {
        imagem.dispose();
      });
      if (recorte == null || !mounted) return;
      foto = recorte;
      upload = null;
    } catch (_) {
      erro = 'Não foi possível abrir a imagem.';
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  Future<void> guardar() async {
    final valor = nome.text.trim();
    if (valor.isEmpty) {
      setState(() => erro = 'Indica o teu nome.');
      return;
    }
    final mudou = valor != widget.perfil.nome;
    if (!mudou && foto == null) {
      Navigator.pop(context, false);
      return;
    }
    setState(() {
      ocupado = true;
      erro = null;
    });
    try {
      if (foto != null) {
        upload ??= await widget.servico.enviarFoto(foto!);
      }
      await widget.servico.atualizar(
        widget.perfil,
        nome: mudou ? valor : null,
        uploadId: upload,
      );
      if (mounted) {
        widget.aoGuardar?.call(valor, upload, foto);
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          ocupado = false;
          erro = 'Não foi possível confirmar a alteração. Verifica a ligação e tenta novamente.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !ocupado,
    child: AlertDialog(
      backgroundColor: AppColors.surface,
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      title: const Text(
        'Editar perfil',
        style: AppTextStyles.pageTitle,
        textAlign: TextAlign.center,
      ),
      content: SizedBox(
        width: 448,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: ClipOval(
                child: SizedBox.square(
                  dimension: MediaQuery.sizeOf(context).shortestSide >= 600
                      ? 152
                      : 104,
                  child: FutureBuilder<Uint8List?>(
                    future: widget.atual,
                    builder: (_, s) {
                      final bytes = foto ?? s.data;
                      final padrao = Image.asset(
                        Perfil.imagemPadrao,
                        fit: BoxFit.cover,
                      );
                      return bytes == null
                          ? padrao
                          : Image.memory(
                              bytes,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => padrao,
                            );
                    },
                  ),
                ),
              ),
            ),
            TextButton.icon(
              onPressed: ocupado ? null : escolher,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Escolher fotografia'),
            ),
            TextField(
              controller: nome,
              enabled: !ocupado,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Nome',
                border: OutlineInputBorder(),
              ),
            ),
            if (erro != null) Text(erro!),
            if (ocupado) const LinearProgressIndicator(),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: ocupado ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: ocupado ? null : guardar,
          child: const Text('Guardar'),
        ),
      ],
    ),
  );
}
