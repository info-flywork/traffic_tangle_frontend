part of '../game_view.dart';

/// Son [GameConfig.urgentSeconds] saniye: süre daralıyor hissi.
bool _isUrgent(int seconds) =>
    seconds > 0 && seconds <= GameConfig.urgentSeconds;

/// Tahtanın arkasında her saniye nabız gibi atan kırmızı uyarı gölgesi.
/// Çocuk (tahta) hiç yeniden kurulmaz: yalnız arkadaki gölge canlanır,
/// böylece çıkış animasyonları kesilmez.
class _UrgentBoardGlow extends StatefulWidget {
  const _UrgentBoardGlow({
    required this.clock,
    required this.active,
    required this.child,
  });

  final LevelClockController clock;

  /// Yalnız oyun sürerken (duraklatma / popup'ta değil).
  final bool active;
  final Widget child;

  @override
  State<_UrgentBoardGlow> createState() => _UrgentBoardGlowState();
}

class _UrgentBoardGlowState extends State<_UrgentBoardGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..value = 1;
  int _last = -1;

  @override
  void initState() {
    super.initState();
    widget.clock.secondsLeft.addListener(_onTick);
  }

  @override
  void didUpdateWidget(_UrgentBoardGlow old) {
    super.didUpdateWidget(old);
    if (!identical(old.clock, widget.clock)) {
      old.clock.secondsLeft.removeListener(_onTick);
      widget.clock.secondsLeft.addListener(_onTick);
    }
  }

  void _onTick() {
    final s = widget.clock.secondsLeft.value;
    if (s == _last) return;
    _last = s;
    if (widget.active && _isUrgent(s)) {
      _pulse.forward(from: 0);
      // Tik tak: her saniye sırayla.
      context.read<GameBloc>().feedback.sound.play(
        s.isEven ? GameSound.tick : GameSound.tock,
        volume: 0.8,
      );
    }
  }

  @override
  void dispose() {
    widget.clock.secondsLeft.removeListener(_onTick);
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      child: widget.child,
      builder: (context, child) {
        final seconds = widget.clock.secondsLeft.value;
        final on = widget.active && _isUrgent(seconds);
        // Saniye her değiştiğinde parlayıp söner; son saniyelerde daha güçlü.
        final strength = 1 - (seconds - 1) / GameConfig.urgentSeconds * 0.5;
        final t = on ? 1 - 0.7 * Curves.easeOut.transform(_pulse.value) : 0.0;
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF2D3A).withValues(
                  alpha: on ? (0.85 * t * strength).clamp(0, 1) : 0,
                ),
                blurRadius: on ? 36 * strength : 0,
                spreadRadius: on ? 6 + 10 * t * strength : 0,
              ),
            ],
          ),
          child: child,
        );
      },
    );
  }
}

/// Süre sayısı: acil anda her saniye büyüyüp titreyerek küçülür.
class _UrgentTick extends StatelessWidget {
  const _UrgentTick({required this.seconds, required this.child});

  final int seconds;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!_isUrgent(seconds)) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(seconds),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      child: child,
      builder: (context, t, child) {
        final fade = 1 - t;
        final dx = math.sin(t * math.pi * 8) * 4 * fade;
        return Transform.translate(
          offset: Offset(dx, 0),
          child: Transform.scale(scale: 1 + 0.35 * fade, child: child),
        );
      },
    );
  }
}
