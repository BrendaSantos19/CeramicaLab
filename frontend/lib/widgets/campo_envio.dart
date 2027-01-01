import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

class CampoEnvio extends StatelessWidget {
  const CampoEnvio({
    super.key,
    required this.controller,
    required this.dica,
    required this.acao,
    required this.enviar,
  });
  final TextEditingController controller;
  final String dica, acao;
  final VoidCallback? enviar;
  @override
  Widget build(BuildContext context) {
    final borda = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.textSecondary),
    );
    return TextField(
      controller: controller,
      maxLength: 1000,
      minLines: 1,
      maxLines: 4,
      enabled: enviar != null,
      decoration: InputDecoration(
        counterText: '',
        hintText: dica,
        filled: true,
        fillColor: AppColors.surface,
        border: borda,
        enabledBorder: borda,
        disabledBorder: borda,
        focusedBorder: borda.copyWith(
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        suffixIcon: IconButton(
          tooltip: acao,
          onPressed: enviar,
          icon: const Icon(Icons.send_rounded, color: AppColors.primary),
        ),
      ),
    );
  }
}
