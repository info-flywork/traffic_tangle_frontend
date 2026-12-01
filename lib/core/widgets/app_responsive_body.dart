import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/utils/responsive/app_breakpoints.dart';

/// Telefon tasarımlı içeriği tablette ortalar ve genişliğini sınırlar;
/// telefonda etkisizdir. Arka plan görselleri / tam ekran yüzeyler bunun
/// dışında kalır (tam genişlik).
class AppResponsiveBody extends StatelessWidget {
  const AppResponsiveBody({
    required this.child,
    this.maxWidth = AppBreakpoints.contentMaxWidth,
    super.key,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
