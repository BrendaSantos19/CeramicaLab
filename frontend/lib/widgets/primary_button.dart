import 'package:material_ui/material_ui.dart';

import 'package:ceramica_lab/core/theme/app_text_styles.dart';
import 'package:ceramica_lab/core/utils/responsive.dart';

class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isWelcome;

  const PrimaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.isWelcome = false,
  });

  @override
  Widget build(BuildContext context) {
    final scale = Responsive.scale(context);

    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        minimumSize: isWelcome
            ? Size(189 * scale, 71 * scale)
            : const Size(0, 48),

        textStyle: isWelcome
            ? AppTextStyles.welcomeButton.copyWith(fontSize: 20 * scale)
            : AppTextStyles.button,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(isWelcome ? 36 * scale : 28),
        ),
      ),

      child: isLoading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(text, textAlign: TextAlign.center),
    );
  }
}
