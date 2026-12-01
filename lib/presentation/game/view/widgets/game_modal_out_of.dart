part of '../game_view.dart';

/// Figma Popup · Süre Bitti: +30 sn (altın) · Tekrar Dene.
class _OutOfModal extends StatelessWidget {
  const _OutOfModal({required this.state});

  final GameReady state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GameBloc>();
    final s = state;
    final level = '${s.snapshot.levelNumber}';
    final carsLeft = '${s.snapshot.carsLeft}';
    return _ModalBody(
      header: AppPopupHeader(
        art: Assets.images.imgTimerClock.image(fit: BoxFit.contain),
        title: s.outOfMoves
            ? LocaleKeys.game_moves_out_title.tr()
            : LocaleKeys.game_timeout_title.tr(),
        body: s.outOfMoves
            ? LocaleKeys.game_moves_out_body.tr(args: [level, carsLeft])
            : LocaleKeys.game_timeout_body.tr(),
      ),
      buttons: [
        AppPopupButton(
          label: s.outOfMoves
              ? LocaleKeys.game_add_moves.tr()
              : LocaleKeys.game_add_time.tr(),
          style: AppPopupButtonStyle.green,
          price: s.outOfMoves
              ? GameConfig.extraMovesPrice
              : GameConfig.extraTimePrice,
          onTap: () => bloc.add(const GameExtraBought()),
        ),
        AppPopupButton(
          label: LocaleKeys.game_retry.tr(),
          onTap: () => bloc.add(const GameRestarted()),
        ),
      ],
    );
  }
}
