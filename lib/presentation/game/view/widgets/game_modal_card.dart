part of '../game_view.dart';

/// Oyun ekranının içindeki popup'lar (Figma Redesign – Clean · 06 Popups):
/// koyu örtü üstünde beyaz kart, sağ üstte kırmızı kapatma.
class GameModalCard extends StatelessWidget {
  const GameModalCard({
    required this.state,
    required this.clock,
    required this.onSettings,
    this.watchAd,
    super.key,
  });

  final GameReady state;
  final LevelClockController clock;
  final VoidCallback onSettings;

  /// Süre bitti kartındaki ödüllü reklam (testte sahte).
  final Future<bool> Function()? watchAd;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GameBloc>();
    final body = switch (state.phase) {
      GamePhase.paused => _PausedModal(state: state, clock: clock),
      GamePhase.resetConfirm => _ResetConfirmModal(state: state),
      GamePhase.hintNoCoin => _HintNoCoinModal(state: state),
      GamePhase.hintNone => const _HintNoneModal(),
      GamePhase.resumeOffer => _ResumeOfferModal(state: state),
      _ => _OutOfModal(state: state, watchAd: watchAd),
    };
    // Kapat: duraklat / ipucu kartlarında kartı kapatır, süre bitince şehre
    // döner; devam teklifinde yok (seçim zorunlu).
    final onClose = switch (state.phase) {
      GamePhase.resumeOffer => null,
      GamePhase.outOfTime => () => bloc.add(const GameCityTapped()),
      _ => () => bloc.add(const GameCardClosed()),
    };
    return ColoredBox(
      color: const Color(0x990A0826),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: switch (state.phase) {
            GamePhase.paused => CandyCard(
              theme: CandyTheme.pause,
              onClose: onClose,
              child: body,
            ),
            GamePhase.outOfTime => CandyCard(
              theme: CandyTheme.timeout,
              onClose: onClose,
              child: body,
            ),
            _ => CandyCard(
              theme: state.phase == GamePhase.resumeOffer
                  ? CandyTheme.pause
                  : CandyTheme.timeout,
              onClose: onClose,
              child: body,
            ),
          },
        ),
      ),
    );
  }
}

/// Popup gövdesi: başlık, isteğe bağlı orta satır, butonlar (14 px aralık).
class _ModalBody extends StatelessWidget {
  const _ModalBody({
    required this.header,
    required this.buttons,
    this.middle,
  });

  final Widget header;
  final Widget? middle;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        header,
        ?middle,
        Column(mainAxisSize: MainAxisSize.min, spacing: 14, children: buttons),
      ],
    );
  }
}
