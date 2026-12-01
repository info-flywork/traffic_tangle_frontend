import 'package:flutter/widgets.dart';

/// Telefon / tablet ayrımı. Kısa kenar >= [tablet] ise tablet.
abstract final class AppBreakpoints {
  static const double tablet = 600;

  /// Telefon için çizilmiş içeriğin tablette alabileceği en fazla genişlik.
  static const double contentMaxWidth = 560;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).shortestSide >= tablet;
}
