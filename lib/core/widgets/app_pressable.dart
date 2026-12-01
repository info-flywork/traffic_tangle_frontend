import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/theme/app_motion.dart';
import 'package:traffic_tangle/core/utils/app_haptics.dart';

/// Basılınca hafifçe küçülen dokunma alanı (mikro etkileşim — skill:
/// flutter-motion): kartlar, liste öğeleri, büyük butonlar. Görünüm değişmez;
/// yalnızca basma hissi. `haptic: true` → seçimde hafif tık.
class AppPressable extends StatefulWidget {
  const AppPressable({
    required this.child,
    required this.onTap,
    this.scale = 0.97,
    this.haptic = false,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap != null && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) AppHaptics.selection().ignore();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: AppMotion.of(context, AppMotion.fast),
        curve: AppMotion.standard,
        child: widget.child,
      ),
    );
  }
}
