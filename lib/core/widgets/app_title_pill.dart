import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';
import 'package:traffic_tangle/core/widgets/app_pressable.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';

/// Üst bar başlık hapı (Figma TitlePill). Genelde dokunulmaz; `onTap` verilirse
/// basma animasyonu eklenir.
class AppTitlePill extends StatelessWidget {
  const AppTitlePill({required this.label, this.onTap, super.key});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pill = DecoratedBox(
      decoration: BoxDecoration(
        color: ColorName.colorYellow100,
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
            color: ColorName.colorOrange800A18,
            offset: Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: ColorName.colorBorder, width: 2),
        ),
        position: DecorationPosition.foreground,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 2),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.title22ExtraBold.copyWith(
                  color: ColorName.colorOrange800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return onTap == null ? pill : AppPressable(onTap: onTap, child: pill);
  }
}
