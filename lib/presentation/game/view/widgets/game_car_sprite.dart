part of '../game_view.dart';

/// Araç görseli: yatay doğrudan; dikey 90° döner (görsel yatay çizilmiş).
class _CarSprite extends StatelessWidget {
  const _CarSprite({
    required this.car,
    required this.width,
    required this.height,
  });

  final CarView car;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final sprite = car.isFrozen
        ? Assets.images.imgCarFrozen2
        : switch (car.color) {
            CarColor.red => Assets.images.imgCarRed2,
            CarColor.blue => Assets.images.imgCarBlue2,
            CarColor.yellow => Assets.images.imgCarYellow3,
            CarColor.green => Assets.images.imgCarGreen2,
          };
    // Figma Car: 2'liler FIT, 3'lü otobüs ayak izini doldurur (FILL).
    final fit = !car.isFrozen && car.color == CarColor.yellow
        ? BoxFit.fill
        : BoxFit.contain;
    return car.axis == CarAxis.horizontal
        ? sprite.image(width: width, height: height, fit: fit)
        : RotatedBox(
            quarterTurns: 1,
            child: sprite.image(width: height, height: width, fit: fit),
          );
  }
}
