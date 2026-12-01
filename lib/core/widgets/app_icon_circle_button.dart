import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/widgets/app_pressable.dart';
import 'package:traffic_tangle/generated/assets.gen.dart';

/// Yuvarlak ikon butonu (geri, duraklat, dişli, modal kapat). Dışa aktarılan
/// SVG 72×72'dir ve 48 px'lik daireyi (12,8,12,16 pay) içerir; yalnızca ikon
/// çizilir, daire `size` kadar yer kaplar. Dokunma alanı ≥ 48.
class AppIconCircleButton extends StatelessWidget {
  const AppIconCircleButton({
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.size = 48,
    super.key,
  });

  final SvgGenImage icon;
  final VoidCallback onTap;
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = size / 48;
    final hit = size < 48 ? 48.0 : size;
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: AppPressable(
        onTap: onTap,
        haptic: true,
        child: SizedBox(
          width: size,
          height: size,
          child: OverflowBox(
            minWidth: hit,
            maxWidth: hit,
            minHeight: hit,
            maxHeight: hit,
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: -12 * s,
                    top: -8 * s,
                    width: 72 * s,
                    height: 72 * s,
                    child: icon.svg(width: 72 * s, height: 72 * s),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
