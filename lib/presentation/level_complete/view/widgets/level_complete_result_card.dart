part of '../level_complete_view.dart';

/// Figma Popup · Bölüm Tamamlandı: oyun arka planı üstünde koyu örtü,
/// üç yıldız, "Harika!", ödül hapı, Devam Et (sıradaki bölüm).
/// Dünya / final sonucu aynı kartı kendi başlığıyla kullanır.
class LevelCompleteResultCard extends StatefulWidget {
  const LevelCompleteResultCard({
    required this.result,
    required this.previousBalance,
    required this.actionsEnabled,
    this.onEntranceEnd,
    this.onCoin,
    super.key,
  });

  final LevelResult result;
  final int previousBalance;
  final bool actionsEnabled;
  final VoidCallback? onEntranceEnd;

  final ValueChanged<bool>? onCoin;
  @override
  State<LevelCompleteResultCard> createState() => _ResultState();
}

class _ResultState extends State<LevelCompleteResultCard>
    with SingleTickerProviderStateMixin {
  final GlobalKey _source = GlobalKey();
  final GlobalKey _target = GlobalKey();
  final GlobalKey _layer = GlobalKey();
  late final _flight = AnimationController(vsync: this)..addListener(_chime);
  int _heard = 0;
  int get reward => widget.result.coinBalance - widget.previousBalance;
  int get _count => reward.clamp(0, 16);
  static const _travel = 520;
  int get _gap => _count <= 6 ? 132 : 76;
  int get _duration => _travel + _count * _gap;
  double get _ms => _flight.value * _duration;
  int get _landed => _flight.isCompleted
      ? _count
      : (((_ms - _travel) / _gap).floor() + 1).clamp(0, _count);
  void _chime() {
    final n = _landed;
    if (n > _heard) {
      _heard = n;
      widget.onCoin?.call(n == _count);
    }
  }

  void _start() {
    widget.onEntranceEnd?.call();
    if (_count == 0 || MediaQuery.disableAnimationsOf(context)) return;
    _flight.duration = Duration(milliseconds: _duration);
    _flight.forward();
  }

  @override
  void dispose() {
    _flight.dispose();
    super.dispose();
  }

  Widget _balance() {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _flight,
      builder: (context, child) {
        final n = reduced ? _count : _landed;
        final phase = ((_ms - _travel - (n - 1) * _gap) / _gap).clamp(0.0, 1.0);
        final pulse = n == 0 || reduced || _flight.isCompleted
            ? 0.0
            : math.sin(phase * math.pi);
        return Transform.scale(
          scale: 1 + 0.08 * pulse,
          child: Container(
            padding: const EdgeInsets.fromLTRB(4, 2, 16, 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: const Color(0xFFFFE582), width: 2),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF9179FA),
                  Color(0xFF473899),
                  Color(0xFF302270),
                ],
              ),
              boxShadow: [
                const BoxShadow(color: Color(0xFF231451), offset: Offset(0, 3)),
                BoxShadow(
                  color: const Color(0xFFFFCC39).withValues(alpha: pulse),
                  blurRadius: 16,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                child!,
                const SizedBox(width: 8),
                Text(
                  '${widget.previousBalance + reward * n ~/ _count}',
                  style: AppTextStyles.title24ExtraBold.copyWith(
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        );
      },
      child: Image.asset(
        'assets/images/shop_coin.png',
        key: _target,
        width: 36,
        height: 36,
      ),
    );
  }

  Widget _coins() => IgnorePointer(
    child: AnimatedBuilder(
      animation: _flight,
      child: Image.asset('assets/images/shop_coin.png', width: 32, height: 32),
      builder: (context, coin) {
        if (!_flight.isAnimating || _ms == 0) return const SizedBox.shrink();
        final layer = _layer.currentContext!.findRenderObject()! as RenderBox;
        Offset center(GlobalKey key) {
          final box = key.currentContext!.findRenderObject()! as RenderBox;
          return box.localToGlobal(
            box.size.center(Offset.zero),
            ancestor: layer,
          );
        }

        final start = center(_source);
        final end = center(_target);
        final items = <Widget>[];
        for (var i = 0; i < _count; i++) {
          final t = (_ms - i * _gap) / _travel;
          if (t < 0 || t >= 1) continue;
          final arc = math.sin(math.pi * t);
          final point =
              Offset.lerp(start, end, t * t)! +
              Offset(
                (i.isEven ? -1 : 1) * arc * (48 + 12 * (i % 4)),
                -arc * 46,
              );
          items.add(
            Positioned(
              left: point.dx - 16,
              top: point.dy - 16,
              child: Transform.scale(
                scaleX: 0.32 + 0.68 * math.cos(t * math.pi * 2).abs(),
                scaleY: 1 + 0.22 * arc,
                child: Transform.rotate(angle: arc * 0.35, child: coin),
              ),
            ),
          );
        }
        return Stack(children: items);
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final world = (r.levelNumber / GameConfig.levelsPerWorld).floor();
    final (title, body) = switch (r.kind) {
      ResultKind.level => (
        LocaleKeys.level_complete_great.tr(),
        LocaleKeys.level_complete_level_done.tr(args: ['${r.levelNumber}']),
      ),
      ResultKind.world => (
        LocaleKeys.world_complete_title.tr(args: ['$world']),
        LocaleKeys.world_complete_body.tr(
          args: ['${GameConfig.levelsPerWorld}', r.nextWorldName ?? ''],
        ),
      ),
      ResultKind.finale => (
        LocaleKeys.final_200_title.tr(),
        LocaleKeys.final_200_body.tr(),
      ),
    };
    // Devam Et: sıradaki bölüm doğrudan açılır; 200. bölümden sonra ana sayfa.
    void next() => r.kind == ResultKind.finale
        ? context.go(RoutePaths.sectionSelect.path)
        : context.read<LevelCompleteBloc>().add(
            const LevelCompleteNextRequested(),
          );
    return ColoredBox(
      color: const Color(0xFF3A3FD8),
      child: Stack(
        key: _layer,
        children: [
          Positioned.fill(
            child: worldBackground(
              r.kind == ResultKind.world ? r.levelNumber + 1 : r.levelNumber,
            ).image(fit: BoxFit.cover),
          ),
          const Positioned.fill(
            child: ColoredBox(color: Color(0x990A0826)),
          ),
          SafeArea(
            child: Column(
              children: [
                if (reward > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 8),
                    child: _balance(),
                  ),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.85, end: 1),
                        duration: AppMotion.of(context, AppMotion.medium),
                        curve: Curves.easeOutBack,
                        onEnd: _start,
                        builder: (context, s, child) =>
                            Transform.scale(scale: s, child: child),
                        child: CandyCard(
                          theme: CandyTheme.win,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 16,
                            children: [
                              CandyHeader(
                                art: const _ThreeStars(),
                                title: title,
                                body: body,
                              ),
                              if (reward > 0)
                                _RewardPill(reward: reward, source: _source),
                              IgnorePointer(
                                ignoring: !widget.actionsEnabled,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: 14,
                                  children: [
                                    CandyButton(
                                      label: LocaleKeys.game_cta_resume.tr(),
                                      style: AppPopupButtonStyle.game,
                                      onTap: next,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (reward > 0) Positioned.fill(child: _coins()),
        ],
      ),
    );
  }
}

/// Ortada büyük, yanlarda küçük üç yıldız.
class _ThreeStars extends StatelessWidget {
  const _ThreeStars();

  @override
  Widget build(BuildContext context) {
    Widget star(double size, int index) => TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.of(context, const Duration(milliseconds: 760)),
      child: Assets.images.imgPopStar.image(width: size, height: size),
      builder: (context, time, child) {
        final t = ((time * 760 - 100 - index * 130) / 400).clamp(0.0, 1.0);
        final pop = Curves.easeOutBack.transform(t);
        final flare = math.sin(math.pi * ((t - .32) / .68).clamp(0.0, 1.0));
        return Transform.translate(
          offset: Offset(0, 26 * (1 - pop)),
          child: Transform.rotate(
            angle: (index == 1 ? 1 : -1) * .48 * (1 - pop),
            child: Transform.scale(
              key: ValueKey('win-star-$index'),
              scale: pop,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  child!,
                  if (flare > 0)
                    Positioned(
                      right: size * .08,
                      top: size * .08,
                      child: IgnorePointer(
                        child: Transform.scale(
                          scale: flare,
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            color: Colors.white,
                            size: size * .28,
                            shadows: const [
                              Shadow(color: Color(0xFFFFBD22), blurRadius: 8),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 248,
        height: 112,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              left: 0,
              bottom: 0,
              child: Transform.rotate(angle: -.26, child: star(90, 0)),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Transform.rotate(angle: .26, child: star(90, 1)),
            ),
            Positioned(top: -8, child: star(118, 2)),
          ],
        ),
      ),
    );
  }
}

/// "+50" hapı: açık gri zemin, coin + değer.
class _RewardPill extends StatelessWidget {
  const _RewardPill({required this.reward, required this.source});
  final GlobalKey source;

  final int reward;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 16, 6),
      decoration: BoxDecoration(
        color: const Color(0xFF30116E),
        border: Border.all(color: const Color(0xFFFFCB42), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xFF250C5B), offset: Offset(0, 3)),
        ],
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Image.asset(
            'assets/images/shop_coin.png',
            key: source,
            width: 36,
            height: 36,
          ),
          Text(
            '+$reward',
            style: AppTextStyles.title24ExtraBold.copyWith(
              fontWeight: FontWeight.w800,
              color: const Color(0xFFFFE75A),
            ),
          ),
        ],
      ),
    );
  }
}
