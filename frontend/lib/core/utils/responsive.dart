import 'package:material_ui/material_ui.dart';

abstract final class Responsive {
  // Largura disponível
  static double width(BuildContext context) {
    return MediaQuery.sizeOf(context).width;
  }

  // Altura disponível
  static double height(BuildContext context) {
    return MediaQuery.sizeOf(context).height;
  }

  // Identificar tablet pela menor dimensão
  static bool isTablet(BuildContext context) {
    return MediaQuery.sizeOf(context).shortestSide >= 600;
  }

  // Identificar orientação horizontal
  static bool isLandscape(BuildContext context) {
    return width(context) > height(context);
  }

  // Escala para textos, botões e decoração
  static double scale(BuildContext context) {
    if (isTablet(context)) {
      return isLandscape(context) ? 1.05 : 1.2;
    }

    return (width(context) / 390).clamp(0.90, 1.05).toDouble();
  }

  // Largura máxima da composição central
  static double illustrationWidth(BuildContext context) {
    final available = width(context);

    if (isTablet(context)) {
      return available.clamp(0.0, 540.0).toDouble();
    }

    return available.clamp(0.0, 430.0).toDouble();
  }
}
