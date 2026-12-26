import 'package:material_ui/material_ui.dart';

import 'package:ceramica_lab/core/theme/app_colors.dart';
import 'package:ceramica_lab/core/theme/app_text_styles.dart';
import 'package:ceramica_lab/core/utils/responsive.dart';

class AuthButton extends StatelessWidget {
  final String text;
  final String iconPath;
  final VoidCallback? onPressed;
  final bool isLoading;

  const AuthButton({
    super.key,
    required this.text,
    required this.iconPath,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final scale = Responsive.scale(context);

    return SizedBox(
      width: 249 * scale,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,

        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.authButtonBackground,
          foregroundColor: AppColors.textMuted,

          minimumSize: Size(0, 57 * scale),

          padding: EdgeInsets.symmetric(
            horizontal: 12 * scale,
            vertical: 12 * scale,
          ),

          side: const BorderSide(color: AppColors.authButtonBorder, width: 1),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12 * scale),
          ),
        ),

        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    iconPath,
                    width: 24 * scale,
                    height: 24 * scale,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),

                  SizedBox(width: 12 * scale),

                  Flexible(
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.authButton.copyWith(
                        fontSize: 14 * scale,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
