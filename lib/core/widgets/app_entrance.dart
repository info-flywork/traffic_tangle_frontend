import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/theme/app_motion.dart';

/// Liste girişi (skill: flutter-motion): ilk yüklemede öğeler sırayla belirip
/// 8 px yukarı kayar (ilk 8 öğe kademeli, sonrası hemen). Yalnızca İLK
/// kurulumda oynar — kaydırırken yeniden kurulan öğe, yenileme ve geri dönüş
/// animasyonsuz (`animate: false`). Hareketi azalt açıksa hiç oynamaz.
///
/// ```dart
/// itemBuilder: (context, i) => AppEntrance(
///   index: i, animate: !state.fromCache, child: PostCard(post: items[i]),
/// ),
/// ```
class AppEntrance extends StatefulWidget {
  const AppEntrance({
    required this.index,
    required this.child,
    this.animate = true,
    super.key,
  });

  final int index;
  final Widget child;
  final bool animate;

  @override
  State<AppEntrance> createState() => _AppEntranceState();
}

class _AppEntranceState extends State<AppEntrance>
    with SingleTickerProviderStateMixin {
  // Kademe gecikmesi zamanlayıcıyla değil eğrinin içinde (Interval): testte
  // bekleyen zamanlayıcı kalmaz, widget kapanınca animasyon da durur
  late final int _slot = widget.index.clamp(0, 7);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppMotion.medium + AppMotion.stagger * _slot,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Interval(
      (AppMotion.stagger * _slot).inMicroseconds /
          (AppMotion.medium + AppMotion.stagger * _slot).inMicroseconds,
      1,
      curve: AppMotion.standard,
    ),
  );

  @override
  void initState() {
    super.initState();
    if (!widget.animate || widget.index >= 8) {
      _c.value = 1;
    } else {
      _c.forward().ignore();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _c.value = 1;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _t,
      child: AnimatedBuilder(
        animation: _t,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 8 * (1 - _t.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
