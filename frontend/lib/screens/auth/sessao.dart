import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_appauth/flutter_appauth.dart';

import 'package:ceramica_lab/services/auth_service.dart';
import 'package:ceramica_lab/screens/auth/login_screen.dart';
import 'package:ceramica_lab/screens/auth/welcome_screen.dart';

class Sessao extends StatefulWidget {
  final AuthService auth;

  final Widget Function(String nome, VoidCallback sair, bool aSair) autenticado;

  const Sessao({super.key, required this.auth, required this.autenticado});

  @override
  State<Sessao> createState() => _SessaoState();
}

class _SessaoState extends State<Sessao> {
  String? nome;

  bool aRestaurar = true;
  bool mostrarLogin = false;
  bool erroRestauracao = false;

  String? operacao;

  @override
  void initState() {
    super.initState();
    restaurarSessao();
  }

  // Verificar a sessão guardada
  Future<void> restaurarSessao() async {
    if (!mounted) return;

    setState(() {
      aRestaurar = true;
      erroRestauracao = false;
    });

    try {
      final utilizador = await widget.auth.restaurar();

      if (!mounted) return;

      setState(() {
        nome = utilizador;
        aRestaurar = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        aRestaurar = false;
        erroRestauracao = true;
      });
    }
  }

  // Iniciar autenticação
  Future<void> entrar(String provedor) async {
    if (operacao != null) return;

    setState(() {
      operacao = provedor;
    });

    try {
      final utilizador = provedor == 'google'
          ? await widget.auth.entrarGoogle()
          : await widget.auth.entrarMicrosoft();

      if (!mounted) return;

      setState(() {
        nome = utilizador;
        mostrarLogin = false;
      });
    } catch (e) {
      if (!mounted) return;

      apresentarErro(e);
    } finally {
      if (mounted) {
        setState(() {
          operacao = null;
        });
      }
    }
  }

  // Terminar sessão
  Future<void> sair() async {
    if (operacao != null) return;

    setState(() {
      operacao = 'sair';
    });

    try {
      await widget.auth.sair();

      if (!mounted) return;

      setState(() {
        nome = null;
        mostrarLogin = false;
      });
    } catch (e) {
      if (!mounted) return;

      apresentarErro(e);
    } finally {
      if (mounted) {
        setState(() {
          operacao = null;
        });
      }
    }
  }

  // Tratar erros de autenticação
  void apresentarErro(Object erro) {
    if (erro is GoogleSignInException &&
        erro.code == GoogleSignInExceptionCode.canceled) {
      return;
    }

    if (erro is FlutterAppAuthUserCancelledException) {
      return;
    }

    String mensagem;

    if (erro is AuthException) {
      mensagem = erro.mensagem;
    } else if (erro is SocketException || erro is TimeoutException) {
      mensagem =
          'Não foi possível ligar ao servidor. '
          'Verifique a ligação.';
    } else if (erro is StateError && erro.message == 'config') {
      mensagem = 'Fornecedor de autenticação por configurar.';
    } else {
      mensagem = 'Operação não concluída. Tente novamente.';
    }

    debugPrint('Tipo de erro: ${erro.runtimeType}');

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensagem)));
  }

  @override
  Widget build(BuildContext context) {
    // Verificação inicial
    if (aRestaurar) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Falha de comunicação ao restaurar
    if (erroRestauracao) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 48),

                const SizedBox(height: 16),

                const Text(
                  'Não foi possível verificar a sua sessão.',
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: restaurarSessao,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Utilizador autenticado
    if (nome != null) {
      return widget.autenticado(nome!, sair, operacao == 'sair');
    }

    // Ecrã de autenticação
    if (mostrarLogin) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && operacao == null) {
            setState(() {
              mostrarLogin = false;
            });
          }
        },
        child: LoginScreen(
          onGoogle: () => entrar('google'),
          onMicrosoft: () => entrar('microsoft'),
          loadingGoogle: operacao == 'google',
          loadingMicrosoft: operacao == 'microsoft',
        ),
      );
    }

    // Ecrã de boas-vindas
    return WelcomeScreen(
      onStart: () {
        setState(() {
          mostrarLogin = true;
        });
      },
    );
  }
}
