part of '../game_view.dart';

/// Altın kronometre (donunca mavi parlar); "Süre" etiketi ekran okuyucuda.
class _GoalClockLabel extends StatelessWidget {
  const _GoalClockLabel({required this.clock});

  final LevelClockController clock;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: clock.frozen,
      builder: (context, frozen, _) => DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: frozen
              ? const [BoxShadow(color: ColorName.colorBlue500, blurRadius: 10)]
              : null,
        ),
        child: Semantics(
          label: LocaleKeys.game_timer_label.tr(),
          child: Assets.images.imgTimerClock.image(width: 32, height: 32),
        ),
      ),
    );
  }
}
