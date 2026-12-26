import 'package:material_ui/material_ui.dart';

import 'package:ceramica_lab/core/theme/app_text_styles.dart';
import 'package:ceramica_lab/widgets/auth_background.dart';
import 'package:ceramica_lab/widgets/primary_button.dart';
import 'package:ceramica_lab/core/utils/responsive.dart';
import 'package:ceramica_lab/widgets/auth_decoration.dart';

class WelcomeScreen extends StatelessWidget {
  final VoidCallback onStart;

  const WelcomeScreen({super.key, required this.onStart});

  @override
  Widget build(BuildContext context) {
    final scale = Responsive.scale(context);
    final tablet = Responsive.isTablet(context);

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
                      SizedBox(height: tablet ? 16 : 32),

                      // Título
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'Cerâmica\nLab',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.welcomeTitle.copyWith(
                            fontSize: 58 * scale,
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

                      SizedBox(height: 12 * scale),

                      // Subtítulo
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          'Aprenda a criar sua\n'
                          'própria cerâmica fria',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.welcomeSubtitle.copyWith(
                            fontSize: 22 * scale,
                          ),
                        ),
                      ),

                      SizedBox(height: 20 * scale),

                      // Botão Começar
                      PrimaryButton(
                        text: 'Começar',
                        isWelcome: true,
                        onPressed: onStart,
                      ),

                      SizedBox(height: 18 * scale),

                      // Composição de cerâmica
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
