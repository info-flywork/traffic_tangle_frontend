import 'package:flutter/material.dart';

/// Küçük, yerinde ilerleme göstergesi (buton içi, liste sonu "daha fazla").
/// Ekranın ilk yüklemesi için KULLANMA — ekranın iskeleti (AppSkeleton) ve
/// AppStateSwitcher kullanılır (AR-30).
class AppLoading extends StatelessWidget {
  const AppLoading({this.size = 20, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox.square(
        dimension: size,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
