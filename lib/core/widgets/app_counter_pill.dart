import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/theme/app_motion.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';
import 'package:traffic_tangle/core/widgets/app_pressable.dart';
import 'package:traffic_tangle/generated/assets.gen.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';

enum AppCounterIcon { coin, star }

enum AppCounterPillStyle { cream, glass }

/// İkon + değer hapı (coin bakiyesi, '+50' ödül, yıldız). `animateValue` true
/// ve değer sayıysa eski → yeni değer sayılarak değişir (`animateFrom` ilk
/// değeri verir, yoksa önceki değerden devam eder).
class AppCounterPill extends StatefulWidget {
  const AppCounterPill({
    required this.icon,
    required this.value,
    this.style = AppCounterPillStyle.cream,
    this.animateValue = false,
    this.animateFrom,
    this.onTap,
    super.key,
  });

  final AppCounterIcon icon;
  final String value;
  final AppCounterPillStyle style;
  final bool animateValue;
  final int? animateFrom;
  final VoidCallback? onTap;

  @override
  State<AppCounterPill> createState() => _AppCounterPillState();
}

class _AppCounterPillState extends State<AppCounterPill> {
  late int? _from = widget.animateFrom ?? int.tryParse(widget.value);

  @override
  void didUpdateWidget(covariant AppCounterPill old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _from = int.tryParse(old.value);
  }

  @override
  Widget build(BuildContext context) {
    final glass = widget.style == AppCounterPillStyle.glass;
    final iconSize = glass ? 34.0 : 32.0;
    final iconImage = switch (widget.icon) {
      AppCounterIcon.coin => Assets.images.imgCoin,
      AppCounterIcon.star => Assets.images.imgStar,
    };
    final valueStyle = glass
        ? AppTextStyles.title24ExtraBold.copyWith(color: ColorName.colorBlue800)
        : AppTextStyles.title22ExtraBold.copyWith(
            color: ColorName.colorOrange800,
          );
    final target = int.tryParse(widget.value);
    final Widget valueText;
    if (widget.animateValue && target != null && _from != null) {
      valueText = TweenAnimationBuilder<int>(
        key: ValueKey(widget.value),
        tween: IntTween(begin: _from, end: target),
        duration: AppMotion.of(context, AppMotion.medium),
        curve: AppMotion.standard,
        builder: (context, v, _) => Text(
          '$v',
          maxLines: 1,
          style: valueStyle,
        ),
      );
    } else {
      valueText = Text(widget.value, maxLines: 1, style: valueStyle);
    }
    final radius = BorderRadius.circular(glass ? 22 : 999);
    final pill = DecoratedBox(
      decoration: BoxDecoration(
        color: glass ? null : ColorName.colorYellow100,
        gradient: glass
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [ColorName.colorYellow50, ColorName.colorYellow1004],
              )
            : null,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: glass
                ? ColorName.colorBlue600A25
                : ColorName.colorOrange800A18,
            offset: Offset(0, glass ? 3 : 4),
            blurRadius: glass ? 6 : 12,
          ),
        ],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: glass ? ColorName.colorWhiteA90 : ColorName.colorBorder,
            width: 2,
          ),
        ),
        position: DecorationPosition.foreground,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: EdgeInsets.only(
              left: 8,
              right: glass ? 26 : 16,
              top: 2,
              bottom: 2,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconImage.image(
                  width: iconSize,
                  height: iconSize,
                  fit: BoxFit.contain,
                  cacheWidth: (iconSize * 3).round(),
                ),
                SizedBox(width: glass ? 14 : 6),
                valueText,
              ],
            ),
          ),
        ),
      ),
    );
    return widget.onTap == null
        ? pill
        : AppPressable(onTap: widget.onTap, child: pill);
  }
}
