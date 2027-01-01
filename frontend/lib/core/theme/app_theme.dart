import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

abstract final class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,

      fontFamily: 'Inter',

      scaffoldBackgroundColor: AppColors.background,

      colorScheme:
          ColorScheme.fromSeed(
            seedColor: AppColors.primary,
            brightness: Brightness.light,
          ).copyWith(
            primary: AppColors.primary,
            secondary: AppColors.secondary,
            surface: AppColors.surface,
            onPrimary: AppColors.white,
            onSurface: AppColors.textPrimary,
            outline: AppColors.border,
            surfaceContainerLowest: AppColors.surface,
            surfaceContainerLow: AppColors.surface,
            surfaceContainer: AppColors.surface,
            surfaceContainerHigh: AppColors.surface,
            surfaceContainerHighest: AppColors.background,
            onSurfaceVariant: AppColors.textPrimary,
            outlineVariant: AppColors.border,
            secondaryContainer: AppColors.border,
            onSecondaryContainer: AppColors.textPrimary,
            primaryContainer: AppColors.background,
            onPrimaryContainer: AppColors.textPrimary,
            surfaceTint: Colors.transparent,
          ),

      textTheme: const TextTheme(
        displayLarge: AppTextStyles.welcomeTitle,
        headlineMedium: AppTextStyles.pageTitle,
        bodyLarge: AppTextStyles.body,
        bodyMedium: AppTextStyles.description,
        bodySmall: AppTextStyles.caption,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.white,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          textStyle: AppTextStyles.button,
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: AppColors.primary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }
}
