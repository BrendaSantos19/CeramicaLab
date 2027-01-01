import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTextStyles {
  // Título principal das boas-vindas
  static const TextStyle welcomeTitle = TextStyle(
    fontFamily: 'Lora',
    fontSize: 58,
    fontWeight: FontWeight.w400,
    color: AppColors.primary,
    height: 1.1,
  );

  // Subtítulo das boas-vindas
  static const TextStyle welcomeSubtitle = TextStyle(
    fontFamily: 'Lora',
    fontSize: 22,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.3,
  );

  // Títulos das páginas
  static const TextStyle pageTitle = TextStyle(
    fontFamily: 'Lora',
    fontSize: 28,
    fontWeight: FontWeight.w400,
    color: AppColors.secondary,
  );

  static final sectionTitle = pageTitle.copyWith(fontSize: 19);
  static final missionTitle = pageTitle.copyWith(fontSize: 14);
  static final sectionSubtitle = caption.copyWith(color: AppColors.textPrimary);
  // Logótipo do cabeçalho
  static const TextStyle logo = TextStyle(
    fontFamily: 'Lora',
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColors.primary,
    height: 1.1,
  );

  // Texto principal
  static const TextStyle body = TextStyle(
    fontFamily: 'Inter',
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
    height: 1.4,
  );

  // Descrições
  static const TextStyle description = TextStyle(
    fontFamily: 'Inter',
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
    height: 1.4,
  );

  // Etiquetas e informações pequenas
  static const TextStyle caption = TextStyle(
    fontFamily: 'Inter',
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  // Botão principal
  static const TextStyle button = TextStyle(
    fontFamily: 'Inter',
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: AppColors.white,
  );

  // Botão das boas-vindas
  static const TextStyle welcomeButton = TextStyle(
    fontFamily: 'Inter',
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.white,
  );

  // Título da autenticação
  static const TextStyle loginTitle = TextStyle(
    fontFamily: 'Lora',
    fontSize: 32,
    fontWeight: FontWeight.w400,
    color: AppColors.primary,
  );

  // Subtítulo da autenticação
  static const TextStyle loginSubtitle = TextStyle(
    fontFamily: 'Lora',
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.3,
  );

  // Texto dos botões de autenticação
  static const TextStyle authButton = TextStyle(
    fontFamily: 'Inter',
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
  );
}
