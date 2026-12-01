import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Figma prototip geçişlerinin karşılığı (tools/design_profile.py → manifest `route.transition`).
enum AppTransition {
  platform,
  none,
  fade,
  slideFromRight,
  slideFromLeft,
  slideFromBottom,
  slideFromTop,
  scale,
}

abstract final class AppPageTransitions {
  static Page<void> page({
    required GoRouterState state,
    required Widget child,
    AppTransition type = AppTransition.platform,
    Duration duration = const Duration(milliseconds: 300),
    Curve curve = Curves.easeOut,
  }) {
    if (type == AppTransition.platform) {
      return MaterialPage<void>(key: state.pageKey, child: child);
    }
    final time = type == AppTransition.none ? Duration.zero : duration;
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: time,
      reverseTransitionDuration: time,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: curve);
        return switch (type) {
          AppTransition.platform || AppTransition.none => child,
          AppTransition.fade => FadeTransition(opacity: curved, child: child),
          AppTransition.scale => ScaleTransition(
            scale: Tween<double>(begin: .92, end: 1).animate(curved),
            child: FadeTransition(opacity: curved, child: child),
          ),
          AppTransition.slideFromRight => _slide(
            curved,
            const Offset(1, 0),
            child,
          ),
          AppTransition.slideFromLeft => _slide(
            curved,
            const Offset(-1, 0),
            child,
          ),
          AppTransition.slideFromBottom => _slide(
            curved,
            const Offset(0, 1),
            child,
          ),
          AppTransition.slideFromTop => _slide(
            curved,
            const Offset(0, -1),
            child,
          ),
        };
      },
    );
  }

  static Widget _slide(
    Animation<double> animation,
    Offset begin,
    Widget child,
  ) => SlideTransition(
    position: Tween<Offset>(begin: begin, end: Offset.zero).animate(animation),
    child: child,
  );
}
