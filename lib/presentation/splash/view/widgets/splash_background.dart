part of '../splash_view.dart';

/// Yeşil zemin: ortası parlak, kenarlara koyulaşan elips (Figma).
class SplashBackground extends StatelessWidget {
  const SplashBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          radius: _EllipseTransform.radiusX,
          colors: [Color(0xFF21C794), Color(0xFF0F9475), Color(0xFF034D3B)],
          stops: [0, 0.45, 1],
          transform: _EllipseTransform(),
        ),
      ),
      child: SizedBox.expand(child: child),
    );
  }
}

/// Daireyi Figma'daki elipse çevirir: yatay yarıçap genişliğin 1,0417 katı,
/// dikey yarıçap yüksekliğin 0,4854 katı.
class _EllipseTransform extends GradientTransform {
  const _EllipseTransform();

  static const double radiusX = 1.0417;
  static const double _radiusY = 0.4854;

  @override
  Matrix4 transform(Rect bounds, {ui.TextDirection? textDirection}) {
    final c = bounds.center;
    final base = radiusX * bounds.shortestSide;
    return Matrix4.translationValues(c.dx, c.dy, 0)
      ..scaleByDouble(
        radiusX * bounds.width / base,
        _radiusY * bounds.height / base,
        1,
        1,
      )
      ..translateByDouble(-c.dx, -c.dy, 0, 1);
  }
}
