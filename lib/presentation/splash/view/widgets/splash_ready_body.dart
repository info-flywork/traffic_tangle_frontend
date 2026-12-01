part of '../splash_view.dart';

/// Animasyon ve yükleme bitti; yazı tam görünür, yönlendirme mixin'de.
class SplashReadyBody extends StatelessWidget {
  const SplashReadyBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const SplashAnimatingBody(animate: false);
  }
}
