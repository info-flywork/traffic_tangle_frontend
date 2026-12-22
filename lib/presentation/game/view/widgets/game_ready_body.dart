part of '../game_view.dart';

/// Oyun ekranı: arka plan + HUD + tahta + araç çubuğu, üstte modal kartlar.
class GameReadyBody extends StatelessWidget {
  const GameReadyBody({
    required this.state,
    required this.clock,
    required this.onSettings,
    super.key,
  });

  final GameReady state;
  final LevelClockController clock;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final s = state;
    return ColoredBox(
      color: const Color(0xFF548CF8),
      child: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/images/puzzle_sky.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          Positioned.fill(
            // Kaydırmasız gövde: tahta kalan alana sığacak kadar küçülür,
            // araç çubuğu kısa ekranlarda kesilmez.
            child: SafeArea(
              minimum: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: _ReadyColumn(state: s, clock: clock),
              ),
            ),
          ),
          if (s.notice?.autoDismiss ?? false)
            Positioned(
              left: 0,
              top: 0,
              child: _NoticeExpiry(key: ValueKey(s.notice), notice: s.notice!),
            ),
          if (s.isModal)
            Positioned.fill(
              child: GameModalCard(
                state: s,
                clock: clock,
                onSettings: onSettings,
              ),
            ),
        ],
      ),
    );
  }
}

/// Süreli bant [GameConfig.noticeSeconds] sonra kapanır (animasyon sayacı;
/// bant değişirse key ile yeniden başlar).
class _NoticeExpiry extends StatefulWidget {
  const _NoticeExpiry({required this.notice, super.key});

  final GameNotice notice;

  @override
  State<_NoticeExpiry> createState() => _NoticeExpiryState();
}

class _NoticeExpiryState extends State<_NoticeExpiry>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(
        vsync: this,
        duration: Duration(
          milliseconds: (GameConfig.noticeSeconds * 1000).round(),
        ),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          context.read<GameBloc>().add(GameNoticeDismissed(widget.notice));
        }
      });

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
