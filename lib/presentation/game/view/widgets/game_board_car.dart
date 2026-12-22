part of '../game_view.dart';

/// Tahtadaki tek bir sürüklenebilir araç (BLoC olaylarına bağlı).
class _BoardCar extends StatelessWidget {
  const _BoardCar({
    required this.car,
    required this.geo,
    required this.origin,
    required this.state,
    required this.hint,
    this.shakeToken,
    super.key,
  });

  /// Yanlış kapı uyarısı: değiştiğinde araç titrer.
  final Object? shakeToken;

  final CarView car;
  final BoardGeometry geo;
  final Offset origin;
  final GameReady state;
  final GameHint? hint;

  @override
  Widget build(BuildContext context) =>
      _ShakeOnToken(token: shakeToken, child: _tile(context));

  Widget _tile(BuildContext context) {
    final bloc = context.read<GameBloc>();
    final interactive =
        state.phase == GamePhase.intro || state.phase == GamePhase.playing;
    final colorPicking = state.phase == GamePhase.colorPicking;
    final picking = colorPicking || state.phase == GamePhase.wandPicking;
    void wand() {
      if (colorPicking) {
        if (!car.isFrozen) bloc.add(GameColorPicked(car.color));
      } else {
        bloc.add(GameCarWanded(car.id));
      }
    }

    if (car.isSnake) {
      return _SnakeTile(
        car: car,
        geo: geo,
        origin: origin,
        session: state.session,
        enabled: interactive && state.session.canDrag(car.id),
        wandMode: picking && !state.session.concealed(car.id),
        highlighted: hint?.car == car.id,
        onDragStart: () => bloc.add(const GameIntroDismissed()),
        onStep: (row, col, {required fromTail}) =>
            bloc.add(GameSnakeStepped(car.id, row, col, fromTail: fromTail)),
        onWand: wand,
        onBump: () => bloc.add(const GameCarBumped()),
      );
    }
    return _GameCarTile(
      car: car,
      geo: geo,
      origin: origin,
      session: state.session,
      enabled: interactive && state.session.canDrag(car.id),
      // Sihirli Çubuk ve Renk Kutusu: araca dokunarak seçilir.
      wandMode: picking,
      highlighted: hint?.car == car.id,
      onDragStart: () => bloc.add(const GameIntroDismissed()),
      onDrop: (cells) => bloc.add(GameCarDropped(car.id, cells)),
      onBump: () => bloc.add(const GameCarBumped()),
      onWand: wand,
    );
  }
}
