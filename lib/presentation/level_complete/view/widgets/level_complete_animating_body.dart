part of '../level_complete_view.dart';

/// Sonuç kartı gövdesi; animasyon ve hazır durumları aynı widget'ı paylaşır
/// ki kart (ve giriş animasyonu) durum değişiminde yeniden kurulmasın.
class LevelCompleteAnimatingBody extends StatelessWidget {
  const LevelCompleteAnimatingBody({
    required LevelCompleteAnimating this.state,
    super.key,
  }) : readyState = null;

  const LevelCompleteAnimatingBody.ready({
    required LevelCompleteReady state,
    super.key,
  }) : readyState = state,
       state = null;

  final LevelCompleteAnimating? state;
  final LevelCompleteReady? readyState;

  @override
  Widget build(BuildContext context) {
    final ready = readyState;
    final animating = state;
    return LevelCompleteResultCard(
      result: ready?.result ?? animating!.result,
      previousBalance: ready?.previousBalance ?? animating!.previousBalance,
      actionsEnabled: ready != null,
      onCoin: context.read<LevelCompleteBloc>().coinArrived,
      onEntranceEnd: ready != null
          ? null
          : () => context.read<LevelCompleteBloc>().add(
              const LevelCompleteAnimationFinished(),
            ),
    );
  }
}
