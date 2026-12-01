part of '../game_view.dart';

/// Araç görseli + vurgu / değnek çerçevesi + donma sayacı.
class _CarOverlay extends StatelessWidget {
  const _CarOverlay({
    required this.car,
    required this.highlighted,
    required this.wandMode,
    required this.image,
  });

  final CarView car;
  final bool highlighted;
  final bool wandMode;
  final Widget image;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: highlighted || wandMode
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: ColorName.colorYellow400,
                width: highlighted ? 3 : 2,
              ),
            )
          : const BoxDecoration(),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(padding: const EdgeInsets.all(2), child: image),
          if (car.isFrozen)
            Text(
              '${car.thawIn}',
              style: AppTextStyles.title22ExtraBold.copyWith(
                color: ColorName.colorTextPrimary,
              ),
            ),
        ],
      ),
    );
  }
}
