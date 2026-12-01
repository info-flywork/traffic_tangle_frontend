import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/theme/app_motion.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';

/// Yatay ilerleme çubuğu; değer değişince AppMotion.medium ile dolar.
/// 18 px (Figma) ya da ince HUD süre çubuğu (`height` küçük, `fillColor`
/// süreye göre) için kullanılır. İç boşluk 18 px'te 3, ince çubukta 0.
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    required this.value,
    this.height = 18,
    this.fillColor,
    this.trackColor,
    this.innerPadding,
    super.key,
  });

  final double value;
  final double height;
  final Color? fillColor;
  final Color? trackColor;
  final double? innerPadding;

  @override
  Widget build(BuildContext context) {
    final pad = innerPadding ?? (height >= 14 ? 3.0 : 0.0);
    final target = value.clamp(0.0, 1.0);
    return Semantics(
      value: '${(target * 100).round()}%',
      child: Container(
        height: height,
        padding: EdgeInsets.all(pad),
        decoration: BoxDecoration(
          color: trackColor ?? ColorName.colorYellow1005,
          borderRadius: BorderRadius.circular(999),
        ),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: target),
          duration: AppMotion.of(context, AppMotion.medium),
          curve: AppMotion.standard,
          builder: (context, v, _) => Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: v,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: fillColor ?? ColorName.colorPrimary,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
