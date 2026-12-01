part of '../game_view.dart';

/// İpucunun gösterdiği aracın üstünde el işaretçisi.
class _BoardHand extends StatelessWidget {
  const _BoardHand({
    required this.hint,
    required this.cars,
    required this.geo,
    required this.origin,
  });

  final GameHint hint;
  final List<CarView> cars;
  final BoardGeometry geo;
  final Offset origin;

  @override
  Widget build(BuildContext context) {
    for (final car in cars) {
      if (car.id == hint.car) {
        return _HandPointer(
          key: ValueKey('hand-${car.id}-${hint.cells}'),
          rect: geo.carRect(car).shift(origin),
          hint: hint,
          pitch: geo.pitch,
        );
      }
    }
    return const SizedBox.shrink();
  }
}
