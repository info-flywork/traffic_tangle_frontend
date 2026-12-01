import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';

/// Krem kart / modal gövdesi. `closeButton` varsayılan olarak sağ üst köşeye (−8, −16) kaydırılır.
class AppCreamCard extends StatelessWidget {
  const AppCreamCard({
    required this.child,
    this.padding = const EdgeInsets.all(26),
    this.width,
    this.closeButton,
    this.closeInside = false,
    super.key,
  });

  final Widget child;
  final EdgeInsets padding;
  final double? width;
  final Widget? closeButton;

  /// true: kapat butonu kartın içinde, başlık satırının sağında (−18, 15);
  /// false: sağ üst köşeden yarı taşar.
  final bool closeInside;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: ColorName.colorYellow100,
        borderRadius: radius,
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
          borderRadius: radius,
          border: Border.all(color: ColorName.colorBorder, width: 2),
        ),
        position: DecorationPosition.foreground,
        child: Padding(padding: padding, child: child),
      ),
    );
    return SizedBox(
      width: width,
      child: closeButton == null
          ? card
          : Stack(
              clipBehavior: Clip.none,
              children: [
                card,
                Positioned(
                  top: closeInside ? 15 : -16,
                  right: closeInside ? 18 : -8,
                  child: closeButton!,
                ),
              ],
            ),
    );
  }
}

/// Kart başlığı: opsiyonel rozet + başlık + gövde (ortalı, yatay 40 boşluk).
class AppCardHeader extends StatelessWidget {
  const AppCardHeader({
    required this.title,
    this.body,
    this.badge,
    this.horizontalPadding = 40,
    super.key,
  });

  final String title;
  final String? body;
  final Widget? badge;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (badge != null) ...[badge!, const SizedBox(height: 16)],
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.display28ExtraBold.copyWith(
                  color: ColorName.colorOrange800,
                ),
              ),
              if (body != null) ...[
                const SizedBox(height: 8),
                Text(
                  body!,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body17SemiBold.copyWith(
                    color: ColorName.colorOrange600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// 88 px daire rozet (kilit, ampul, coin, yeniden dene ikonu için).
class AppCardBadge extends StatelessWidget {
  const AppCardBadge({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      height: 88,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: ColorName.colorYellow1005,
        shape: BoxShape.circle,
      ),
      child: child,
    );
  }
}
