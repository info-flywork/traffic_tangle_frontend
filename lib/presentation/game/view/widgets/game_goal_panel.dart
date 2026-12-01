part of '../game_view.dart';

/// Figma Redesign – Clean TopBar: duraklat · başlık + süre hapı · yeniden
/// başlat.
class GameGoalPanel extends StatelessWidget {
  const GameGoalPanel({
    required this.clock,
    required this.levelNumber,
    required this.onPause,
    required this.onRestart,
    super.key,
  });

  final LevelClockController clock;
  final int levelNumber;
  final VoidCallback? onPause;
  final VoidCallback? onRestart;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        _HudBlueButton(
          icon: Assets.icons.icPause,
          label: LocaleKeys.game_pause.tr(),
          onTap: onPause,
        ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Text(
                LocaleKeys.game_level_title.tr(args: ['$levelNumber']),
                maxLines: 1,
                style: AppTextStyles.title24ExtraBold.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                  shadows: const [
                    Shadow(color: Color(0x8C0D1A4D), offset: Offset(0, 2)),
                  ],
                ),
              ),
              _TimerPill(clock: clock),
            ],
          ),
        ),
        _HudBlueButton(
          icon: Assets.icons.icRestart,
          label: LocaleKeys.game_cta_reset_level.tr(),
          onTap: onRestart,
        ),
      ],
    );
  }
}

/// 44 px mavi kare buton (Duraklat / Yeniden başlat).
class _HudBlueButton extends StatelessWidget {
  const _HudBlueButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final SvgGenImage icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: AppPressable(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF2F7BEA),
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(color: Color(0xFF1B55B5), offset: Offset(0, 4)),
            ],
          ),
          child: SizedBox.square(
            dimension: 24,
            child: Center(child: icon.svg()),
          ),
        ),
      ),
    );
  }
}

/// Koyu süre hapı: çalar saat + mm:ss (donunca saat mavi parlar).
class _TimerPill extends StatelessWidget {
  const _TimerPill({required this.clock});

  final LevelClockController clock;

  static String _mmss(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: clock.secondsLeft,
      builder: (context, seconds, _) {
        final urgent = _isUrgent(seconds);
        return _UrgentTick(
          seconds: seconds,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.fromLTRB(4, 3, 14, 3),
            decoration: BoxDecoration(
              color: urgent ? const Color(0xFFE5303A) : const Color(0xFF181E3E),
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: urgent
                      ? const Color(0xFF8A0F18)
                      : const Color(0xFF080C1E),
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                _GoalClockLabel(clock: clock),
                Text(
                  _mmss(seconds),
                  style: AppTextStyles.title24ExtraBold.copyWith(
                    color: Colors.white,
                    fontSize: urgent ? 24 : 20,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
