import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/theme/app_motion.dart';

/// AR-30: ekran durumları (yükleniyor → içerik → boş / hata) arasında ani
/// değişim yerine kısa bir geçiş. Her durumun kökü farklı tipte olduğundan
/// AnimatedSwitcher hangi çocuğun değiştiğini anlar; aynı tipte iki durum
/// varsa (ör. iki farklı liste) [ValueKey] ver.
///
/// ```dart
/// AppStateSwitcher(
///   child: switch (state) {
///     CvsLoading() => const CvsSkeletonBody(),
///     CvsLoaded(:final items) => CvsLoadedBody(items: items),
///     CvsError(:final message) => CvsErrorBody(message: message),
///   },
/// )
/// ```
class AppStateSwitcher extends StatelessWidget {
  const AppStateSwitcher({
    required this.child,
    this.duration = AppMotion.medium,
    super.key,
  });

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppMotion.of(context, duration),
      switchInCurve: AppMotion.standard,
      switchOutCurve: AppMotion.exit,
      // Yeni içerik üstte, eskisi altta solar; yükseklik zıplamaz
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.015),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
