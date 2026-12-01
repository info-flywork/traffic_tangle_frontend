import 'package:flutter/material.dart';

/// Uygulama geneli kaydırma: iOS'ta da esneme yok (ClampingScrollPhysics).
/// `app.dart`: `MaterialApp.router(scrollBehavior: AppScrollBehavior())`.
/// Bir yerde esneme gerçekten gerekiyorsa o widget'a açıkça `physics:` ver.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();
}
