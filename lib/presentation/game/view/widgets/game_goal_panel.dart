part of '../game_view.dart';

class GameGoalPanel extends StatelessWidget {
  const GameGoalPanel({
    required this.clock,
    required this.levelNumber,
    required this.coins,
    required this.onPause,
    required this.onRestart,
    super.key,
  });

  final LevelClockController clock;
  final int levelNumber;
  final int coins;
  final VoidCallback? onPause;
  final VoidCallback? onRestart;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 7,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            spacing: 8,
            children: [
              _HudBlueButton(
                icon: Assets.icons.icPause,
                label: LocaleKeys.game_pause.tr(),
                onTap: onPause,
              ),
              Expanded(child: _HudBadge(text: '$coins', coin: true)),
              Expanded(
                child: _HudBadge(
                  text: LocaleKeys.game_level_title.tr(args: ['$levelNumber']),
                ),
              ),
              _HudBlueButton(
                icon: Assets.icons.icRestart,
                label: LocaleKeys.game_cta_reset_level.tr(),
                onTap: onRestart,
              ),
            ],
          ),
        ),
        _TimerPill(clock: clock),
      ],
    );
  }
}

BoxDecoration _hudSurface({
  bool button = false,
  bool urgent = false,
  bool level = false,
}) {
  final colors = urgent
      ? const [0xFFFF9A95, 0xFFF84462, 0xFFCA1547, 0xFF901A48]
      : button
      ? const [0xFFA5FFFF, 0xFF24D5FF, 0xFF1476F4, 0xFF2344B2]
      : level
      ? const [0xFFC1A3FF, 0xFF9361F5, 0xFF6135C1, 0xFF482394]
      : const [0xFF8888F7, 0xFF515AC1, 0xFF343882, 0xFF292773];
  return BoxDecoration(
    borderRadius: BorderRadius.circular(button ? 16 : 24),
    border: Border.all(
      color: urgent ? const Color(0xFFFFD4AC) : const Color(0xFFDDF9FF),
      width: 2,
    ),
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: const [0, .24, .76, 1],
      colors: colors.map(Color.new).toList(),
    ),
    boxShadow: [
      BoxShadow(color: Color(colors.last), offset: const Offset(0, 3)),
      const BoxShadow(
        color: Color(0x44332778),
        offset: Offset(0, 5),
        blurRadius: 5,
      ),
    ],
  );
}

class _HudBadge extends StatelessWidget {
  const _HudBadge({required this.text, this.coin = false});
  final String text;
  final bool coin;
  @override
  Widget build(BuildContext context) => Container(
    height: 36,
    decoration: _hudSurface(level: !coin),
    padding: EdgeInsets.fromLTRB(coin ? 2 : 8, 0, 8, 0),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (coin) ...[
          Image.asset('assets/images/shop_coin.png', width: 30, height: 30),
          const SizedBox(width: 3),
        ],
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              maxLines: 1,
              style: AppTextStyles.title24ExtraBold.copyWith(
                fontSize: 18,
                height: 1.1,
                color: Colors.white,
                fontWeight: FontWeight.w900,
                shadows: const [
                  Shadow(color: Color(0xFF32216D), offset: Offset(0, 2)),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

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
          decoration: _hudSurface(button: true),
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
            decoration: _hudSurface(urgent: urgent),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                _GoalClockLabel(clock: clock),
                Text(
                  _mmss(seconds),
                  style: AppTextStyles.title24ExtraBold.copyWith(
                    color: Colors.white,
                    fontSize: urgent ? 26 : 24,
                    shadows: const [
                      Shadow(color: Color(0x99302062), offset: Offset(0, 2)),
                    ],
                    fontWeight: FontWeight.w900,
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
