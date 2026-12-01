import 'package:flutter/material.dart';
import 'package:traffic_tangle/generated/assets.gen.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';

enum AppBackdropImage { city, game, celebrate, cityHome }

/// Tam ekran arka plan görseli + içerik. `dimmed` modal scrim ekler.
/// `safeArea: false` → ekran Figma'nın kendi üst / alt boşluğunu (54 / 34)
/// verir (çift sayım olmasın); alta SafeArea hiçbir zaman eklenmez.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({
    required this.image,
    required this.child,
    this.dimmed = false,
    this.safeArea = true,
    super.key,
  });

  final AppBackdropImage image;
  final Widget child;
  final bool dimmed;
  final bool safeArea;

  AssetGenImage get _asset => switch (image) {
    AppBackdropImage.city => Assets.images.imgBgCity,
    AppBackdropImage.game => Assets.images.imgBgGame,
    AppBackdropImage.celebrate => Assets.images.imgBgCelebrate,
    AppBackdropImage.cityHome => Assets.images.imgCityHomeBackground,
  };

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final cacheWidth = (mq.size.width * mq.devicePixelRatio).round();
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: _asset.image(
            fit: BoxFit.cover,
            cacheWidth: cacheWidth,
          ),
        ),
        if (dimmed)
          const Positioned.fill(
            child: ColoredBox(color: ColorName.colorOrange900A75),
          ),
        if (safeArea) SafeArea(bottom: false, child: child) else child,
      ],
    );
  }
}
