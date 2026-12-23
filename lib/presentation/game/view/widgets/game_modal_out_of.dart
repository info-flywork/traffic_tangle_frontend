part of '../game_view.dart';

/// Süre Bitti: +30 sn (altın) · reklam izle, +30 sn · Tekrar Dene.
class _OutOfModal extends StatelessWidget {
  const _OutOfModal({required this.state, this.watchAd});

  final GameReady state;

  /// Reklamı gösterir; varsayılan [AppAds.showRewarded].
  final Future<bool> Function()? watchAd;

  /// Hak yalnız reklam sonuna kadar izlenince verilir. Reklam sürerken oyun
  /// müziği susar.
  Future<void> _watchAd(BuildContext context, GameBloc bloc) async {
    final sound = bloc.feedback.sound..stopMusic();
    var earned = false;
    try {
      earned = await (watchAd ?? AppAds.instance.showRewarded)();
    } on Object catch (e) {
      debugPrint('reklamla devam: $e');
    } finally {
      sound.startMusic();
    }
    if (earned) {
      if (!bloc.isClosed) bloc.add(const GameExtraEarned());
      return;
    }
    if (!context.mounted) return;
    AppSnackbar.show(
      context: context,
      text: LocaleKeys.game_ad_not_finished.tr(),
      type: SnackBarType.failure,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GameBloc>();
    final s = state;
    final level = '${s.snapshot.levelNumber}';
    final carsLeft = '${s.snapshot.carsLeft}';
    // "Reklam izle" yalnız reklam yüklüyken ve bu denemede kullanılmadıysa
    return ValueListenableBuilder<bool>(
      valueListenable: AppAds.instance.rewardedReady,
      builder: (_, adReady, _) => _ModalBody(
        header: CandyHeader(
          art: Assets.images.imgTimerClock.image(fit: BoxFit.contain),
          title: s.outOfMoves
              ? LocaleKeys.game_moves_out_title.tr()
              : LocaleKeys.game_timeout_title.tr(),
          body: s.outOfMoves
              ? LocaleKeys.game_moves_out_body.tr(args: [level, carsLeft])
              : LocaleKeys.game_timeout_body.tr(),
        ),
        buttons: [
          CandyButton(
            label: s.outOfMoves
                ? LocaleKeys.game_add_moves.tr()
                : LocaleKeys.game_add_time.tr(),
            style: AppPopupButtonStyle.green,
            price: s.outOfMoves
                ? GameConfig.extraMovesPrice
                : GameConfig.extraTimePrice,
            onTap: () => bloc.add(const GameExtraBought()),
          ),
          if (adReady && !s.session.adContinueUsed)
            CandyButton(
              label: s.outOfMoves
                  ? LocaleKeys.game_watch_ad_moves.tr()
                  : LocaleKeys.game_watch_ad_time.tr(),
              style: AppPopupButtonStyle.secondary,
              symbol: Icons.ondemand_video_rounded,
              onTap: () => _watchAd(context, bloc),
            ),
          CandyButton(
            label: LocaleKeys.game_retry.tr(),
            onTap: () => bloc.add(const GameRestarted()),
          ),
        ],
      ),
    );
  }
}
