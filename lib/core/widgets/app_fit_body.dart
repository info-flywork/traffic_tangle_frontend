import 'package:flutter/material.dart';

/// Figma'da tek sayfaya sığan ekranların gövdesi: Figma boyutundaki cihazda
/// kaydırmasız tek sayfa (Spacer / Expanded çalışır), daha küçük ekranda
/// taşmak yerine kayar. Liste / uzun içerik için kullanma — ListView kullan.
class AppFitBody extends StatelessWidget {
  const AppFitBody({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.scrollable = true,
    super.key,
  });

  /// Genelde `Column` (içinde `Spacer` / `Expanded` olabilir).
  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Kapalıysa içerik kaymaz (sürükleme jestleri kaydırıcıyla yarışmasın).
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: scrollable
            ? const ClampingScrollPhysics()
            : const NeverScrollableScrollPhysics(),
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight:
                constraints.maxHeight -
                padding.resolve(TextDirection.ltr).vertical,
          ),
          child: IntrinsicHeight(child: child),
        ),
      ),
    );
  }
}
