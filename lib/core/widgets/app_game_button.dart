import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/theme/app_motion.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';
import 'package:traffic_tangle/core/utils/app_haptics.dart';
import 'package:traffic_tangle/generated/assets.gen.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';

enum AppGameButtonVariant { green, blue, red, cream, disabled }

enum AppGameButtonSize { large, medium }

/// Oyunun 3B "kalın tabanlı" butonu. Basınca 3 px iner, alt gölge 5 → 2 olur.
/// `onPressed` null → %50 opak. `disabled` varyantı yalnızca görünümdür
/// (onPressed verilebilir).
class AppGameButton extends StatefulWidget {
  const AppGameButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AppGameButtonVariant.green,
    this.size = AppGameButtonSize.large,
    this.trailing,
    this.autofocus = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final SvgGenImage? icon;
  final AppGameButtonVariant variant;
  final AppGameButtonSize size;
  final Widget? trailing;
  final bool autofocus;

  @override
  State<AppGameButton> createState() => _AppGameButtonState();
}

class _AppGameButtonState extends State<AppGameButton> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onPressed != null && _down != v) setState(() => _down = v);
  }

  (Color, Color) get _colors => switch (widget.variant) {
    AppGameButtonVariant.green => (
      ColorName.colorPrimary,
      ColorName.colorGreen700,
    ),
    AppGameButtonVariant.blue => (
      ColorName.colorBlue400,
      ColorName.colorBlue600,
    ),
    AppGameButtonVariant.red => (
      ColorName.colorRed400,
      ColorName.colorRed600,
    ),
    AppGameButtonVariant.cream => (
      ColorName.colorYellow100,
      ColorName.colorBorder,
    ),
    AppGameButtonVariant.disabled => (
      ColorName.colorGray200,
      ColorName.colorGray300,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final large = widget.size == AppGameButtonSize.large;
    final (face, base) = _colors;
    final cream = widget.variant == AppGameButtonVariant.cream;
    final labelColor = switch (widget.variant) {
      AppGameButtonVariant.cream => ColorName.colorOrange800,
      AppGameButtonVariant.disabled => ColorName.colorOrange600,
      _ => ColorName.colorTextPrimary,
    };
    final labelStyle =
        (large
                ? AppTextStyles.title24ExtraBold
                : AppTextStyles.title18ExtraBold)
            .copyWith(color: labelColor);
    final iconSize = large ? 28.0 : 22.0;
    final radius = BorderRadius.circular(18);
    final duration = AppMotion.of(context, AppMotion.fast);
    final enabled = widget.onPressed != null;

    final content = Padding(
      padding: EdgeInsets.symmetric(horizontal: large ? 28 : 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.icon != null) ...[
            widget.icon!.svg(width: iconSize, height: iconSize),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: labelStyle,
            ),
          ),
          if (widget.trailing != null) ...[
            const SizedBox(width: 10),
            widget.trailing!,
          ],
        ],
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: enabled
            ? () {
                AppHaptics.selection().ignore();
                widget.onPressed!();
              }
            : null,
        child: AnimatedOpacity(
          opacity: enabled ? 1 : .5,
          duration: duration,
          child: Padding(
            // Alt sert gölge için yer (yerleşimi değiştirmez: Figma yüksekliği
            // gölgeyi içermez, taşma çizilir)
            padding: EdgeInsets.zero,
            child: AnimatedContainer(
              duration: duration,
              curve: AppMotion.standard,
              transform: Matrix4.translationValues(0, _down ? 3 : 0, 0),
              height: large ? 68 : 56,
              decoration: BoxDecoration(
                color: face,
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: base,
                    offset: Offset(0, _down ? 2 : 5),
                  ),
                ],
              ),
              foregroundDecoration: cream
                  ? BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(
                        color: ColorName.colorBorder,
                        width: 2,
                      ),
                    )
                  : null,
              child: ClipRRect(
                borderRadius: radius,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // İç üst parlama (inset 0,2 colorWhiteA35)
                    const Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      height: 2,
                      child: ColoredBox(color: ColorName.colorWhiteA35),
                    ),
                    content,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
