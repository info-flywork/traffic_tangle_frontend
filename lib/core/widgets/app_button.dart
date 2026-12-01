import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/theme/app_spacing.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';

enum AppButtonVariant { primary, secondary }

class AppButton extends StatelessWidget {
  const AppButton({
    required this.text,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.height = 52,
    this.isLoading = false,
    super.key,
  });

  final String text;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final double height;

  /// AR-29: istek sürerken buton yerinde küçük gösterge (ekranı kilitleyen
  /// diyalog yok); ölçü değişmez, çift dokunma engellenir.
  final bool isLoading;

  static void _busy() {}

  @override
  Widget build(BuildContext context) {
    final isPrimary = variant == AppButtonVariant.primary;
    // colorScheme: açık/karanlık temada doğru renk (karanlık tema yalnızca tasarımda varsa)
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      height: height,
      child: TextButton(
        // yükleniyorken etkin görünür ama ikinci dokunuşu yutar
        onPressed: isLoading ? _busy : onPressed,
        style: TextButton.styleFrom(
          backgroundColor: isPrimary ? colors.primary : colors.surface,
          foregroundColor: isPrimary ? colors.onPrimary : colors.onSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.m),
            side: isPrimary
                ? BorderSide.none
                : BorderSide(color: colors.outline),
          ),
          textStyle: AppTextStyles.labelLarge,
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: isLoading
              ? SizedBox.square(
                  key: const ValueKey('loading'),
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: isPrimary ? colors.onPrimary : colors.primary,
                  ),
                )
              : Text(text, key: const ValueKey('text')),
        ),
      ),
    );
  }
}
