import 'package:material_ui/material_ui.dart';

import 'package:ceramica_lab/core/theme/app_text_styles.dart';
import 'package:ceramica_lab/core/utils/responsive.dart';
import 'package:ceramica_lab/widgets/auth_background.dart';
import 'package:ceramica_lab/widgets/auth_button.dart';
import 'package:ceramica_lab/widgets/auth_decoration.dart';

class LoginScreen extends StatelessWidget {
  final VoidCallback onGoogle;
  final VoidCallback onMicrosoft;
  final bool loadingGoogle;
  final bool loadingMicrosoft;

  const LoginScreen({
    super.key,
    required this.onGoogle,
    required this.onMicrosoft,
    this.loadingGoogle = false,
    this.loadingMicrosoft = false,
  });

  @override
  Widget build(BuildContext context) {
    final scale = Responsive.scale(context);
    final tablet = Responsive.isTablet(context);

    final ocupado = loadingGoogle || loadingMicrosoft;

    return AuthBackground(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),

              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Cabeçalho
                  const AuthHeader(),

                  // Conteúdo principal
                  Column(
                    children: [
                      SizedBox(height: tablet ? 32 : 48),

                      // Título
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'CERÂMICA LAB',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.loginTitle.copyWith(
                            fontSize: 32 * scale,
                          ),
                        ),
                      ),

                      SizedBox(height: 12 * scale),

                      // Divisor botânico
                      Image.asset(
                        'assets/images/divisor_botanico.png',
                        width: 218 * scale,
                        height: 21 * scale,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),

                      SizedBox(height: 18 * scale),

                      // Subtítulo
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          'Aprenda a criar sua\n'
                          'própria cerâmica fria',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.loginSubtitle.copyWith(
                            fontSize: 15 * scale,
                          ),
                        ),
                      ),

                      SizedBox(height: 20 * scale),

                      // Login Microsoft
                      AuthButton(
                        text: 'Login Microsoft',
                        iconPath: 'assets/icons/microsoft.png',
                        onPressed: ocupado ? null : onMicrosoft,
                        isLoading: loadingMicrosoft,
                      ),

                      SizedBox(height: 8 * scale),

                      // Login Google
                      AuthButton(
                        text: 'Login Google',
                        iconPath: 'assets/icons/google.png',
                        onPressed: ocupado ? null : onGoogle,
                        isLoading: loadingGoogle,
                      ),

                      SizedBox(height: 18 * scale),

                      // Ilustrações
                      const AuthIllustration(),
                    ],
                  ),

                  // Rodapé
                  const AuthFooter(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
