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
          rect: _hintRect(geo, car).shift(origin),
          hint: hint,
          pitch: geo.pitch,
        );
      }
    }
    return const SizedBox.shrink();
  }
}

/// İpucu / öğretici işaretinin dayandığı kutu: yılanda baş hücresi (el ve ok
/// başın gideceği yönü gösterir), düz araçta aracın tamamı.
Rect _hintRect(BoardGeometry geo, CarView car) {
  final body = car.body;
  if (body == null) return geo.carRect(car);
  final (r, c) = body.first;
  return geo.cellOrigin(r, c) & Size.square(geo.cellSize);
}
