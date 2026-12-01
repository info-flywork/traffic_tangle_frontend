import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/theme/app_motion.dart';

/// AR-30: ilk yüklemede ekranın ortasında dönen çark yerine içeriğin
/// iskeleti. Ekranın kendi `<Ekran>SkeletonBody` widget'ı yüklü düzeni
/// [AppSkeletonBox]'larla taklit eder (aynı boşluklar, aynı kart ölçüleri);
/// [AppSkeleton] hepsine tek bir parıltı uygular.
class AppSkeleton extends StatefulWidget {
  const AppSkeleton({required this.child, super.key});

  final Widget child;

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with TickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  // Hızlı cevapta yanıp sönmesin: iskelet AppMotion.indicatorDelay'den sonra
  // belirir (zamanlayıcı yok — animasyonun içinde).
  late final AnimationController _appear = AnimationController(
    vsync: this,
    duration: AppMotion.indicatorDelay + AppMotion.fast,
  )..forward().ignore();
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _appear,
    curve: Interval(
      AppMotion.indicatorDelay.inMicroseconds /
          (AppMotion.indicatorDelay + AppMotion.fast).inMicroseconds,
      1,
    ),
  );

  @override
  void dispose() {
    _controller.dispose();
    _appear.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Erişilebilirlik: "hareketi azalt" açıksa parıltı yok
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return FadeTransition(opacity: _opacity, child: _shimmer(context));
  }

  Widget _shimmer(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final base = colors.onSurface.withValues(alpha: 0.06);
    final shine = colors.onSurface.withValues(alpha: 0.12);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          colors: [base, shine, base],
          stops: const [0.25, 0.5, 0.75],
          begin: Alignment(-1.5 + 3 * _controller.value, 0),
          end: Alignment(-0.5 + 3 * _controller.value, 0),
        ).createShader(bounds),
        child: child,
      ),
      child: ExcludeSemantics(child: widget.child),
    );
  }
}

/// İskeletin tek parçası (metin satırı, avatar, kart).
class AppSkeletonBox extends StatelessWidget {
  const AppSkeletonBox({
    this.width,
    this.height = 14,
    this.radius = 8,
    this.circle = false,
    super.key,
  });

  final double? width;
  final double height;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: circle ? height : width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06),
        borderRadius: circle ? null : BorderRadius.circular(radius),
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
      ),
    );
  }
}
