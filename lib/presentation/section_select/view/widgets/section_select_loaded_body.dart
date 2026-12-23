part of '../section_select_view.dart';

/// Ana sayfa: başlık, can, altın ve bölüm yolu,
/// Oyna butonu, alt sekme çubuğu (Mağaza · Başla · Ayarlar).
class SectionSelectLoadedBody extends StatelessWidget {
  const SectionSelectLoadedBody({
    required this.state,
    required this.onLevelTap,
    super.key,
  });

  final SectionSelectLoaded state;
  final ValueChanged<int> onLevelTap;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final current = s.currentLevel;
    final top = MediaQuery.paddingOf(context).top;
    return AppCleanShell(
      active: AppTab.home,
      onPlay: () => onLevelTap(current),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, top + 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        LocaleKeys.game_level_title.tr(args: ['$current']),
                        style: AppCleanText.heavy(
                          27,
                        ).copyWith(shadows: _outline(const Color(0xFF202174))),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 9,
                        children: [
                          const AppLivesPill(),
                          AppCoinStatPill(
                            coins: s.coins,
                            onPlus: () => context.go(RoutePaths.store.path),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: _LevelPath(state: s, onLevelTap: onLevelTap),
            ),
            Center(child: _PlayButton(onTap: () => onLevelTap(current))),
          ],
        ),
      ),
    );
  }
}

/// Aşağıdan yukarı kıvrımlı bölüm yolu. En altta oynanacak bölüm durur,
/// üstünde sıradakiler; geçilmiş bölümler hiç gösterilmez.
class _LevelPath extends StatefulWidget {
  const _LevelPath({required this.state, required this.onLevelTap});

  final SectionSelectLoaded state;
  final ValueChanged<int> onLevelTap;

  @override
  State<_LevelPath> createState() => _LevelPathState();
}

class _LevelPathState extends State<_LevelPath> {
  static const double _node = 95;
  static const double _gap = 23;
  static const double _extent = _node + _gap;

  /// Oynanacak bölüm yolun başında, diğerlerinden büyük durur.
  static const double _currentScale = 1.35;

  final ScrollController _controller = ScrollController();

  @override
  void didUpdateWidget(_LevelPath old) {
    super.didUpdateWidget(old);
    // Bölüm geçilince yol yeni bölümden başlar.
    if (old.state.currentLevel != widget.state.currentLevel &&
        _controller.hasClients) {
      _controller.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final current = s.currentLevel;
    return ShaderMask(
      // Üst kenarda yol yumuşakça kaybolur.
      shaderCallback: (r) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Colors.white],
        stops: [0, 0.18],
      ).createShader(r),
      blendMode: BlendMode.dstIn,
      child: ListView.builder(
        controller: _controller,
        reverse: true,
        itemExtent: _extent,
        padding: const EdgeInsets.only(top: 90, bottom: 34),
        // Son bölümün üstünde "devamı gelecek" gizemli düğüm.
        itemCount: s.totalLevels - current + 2,
        itemBuilder: (context, i) {
          final level = current + i;
          final mystery = level > s.totalLevels;
          final status = mystery
              ? LevelTileStatus.locked
              : level == current
              ? null
              : s.statusOf(level);
          final dx = math.min(70.0, MediaQuery.sizeOf(context).width * 0.18);
          // Yol her zaman ortadan (oynanacak bölümden) başlar.
          double x(int n) => [0.0, dx, 0.0, -dx][(n - current) % 4];
          return Stack(
            alignment: Alignment.topCenter,
            clipBehavior: Clip.none,
            children: [
              if (!mystery)
                Positioned(
                  top: -_extent + _node / 2,
                  height: _extent,
                  width: 2 * dx + 8,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _Road(x(level), x(level + 1)),
                    ),
                  ),
                ),
              Transform.translate(
                offset: Offset(x(level), 0),
                child: Stack(
                  alignment: Alignment.topCenter,
                  clipBehavior: Clip.none,
                  children: [
                    Transform.scale(
                      scale: status == null ? _currentScale : 1,
                      child: _LevelNode(
                        level: level,
                        status: status,
                        mystery: mystery,
                        onTap: mystery ? null : () => widget.onLevelTap(level),
                      ),
                    ),
                    // Yol düğüme alttan bağlanır; yazı üstte durur.
                    if (mystery)
                      Positioned(
                        top: -8,
                        child: Text(
                          LocaleKeys.store_coming_soon.tr(),
                          style: AppCleanText.heavy(13),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

List<Shadow> _outline(Color color) => [
  for (final x in [-1.3, 1.3])
    for (final y in [-1.3, 1.3]) Shadow(color: color, offset: Offset(x, y)),
  Shadow(color: color, offset: const Offset(0, 3), blurRadius: 1),
];

class _Road extends CustomPainter {
  const _Road(this.start, this.end);
  final double start;
  final double end;
  @override
  void paint(Canvas canvas, Size size) {
    final a = size.width / 2 + start, b = size.width / 2 + end, h = size.height;
    final path = Path()
      ..moveTo(a, h)
      ..cubicTo(a, h * .51, b, h * .49, b, 0);
    final paint = Paint()..style = PaintingStyle.stroke;
    void line(double width, Color color) {
      paint
        ..strokeWidth = width
        ..color = color;
      canvas.drawPath(path, paint);
    }

    line(25, const Color(0x5520106D));
    line(21, const Color(0xFFAAA4EF));
    line(16, const Color(0xFF49489D));
    final m = path.computeMetrics().first;
    paint
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = Colors.white;
    for (double d = 7; d < m.length; d += 15) {
      canvas.drawPath(m.extractPath(d, d + 5), paint);
    }
  }

  @override
  bool shouldRepaint(_Road old) => start != old.start || end != old.end;
}

class _LevelNode extends StatelessWidget {
  const _LevelNode({
    required this.level,
    required this.status,
    required this.onTap,
    required this.mystery,
  });
  final int level;
  final LevelTileStatus? status;
  final VoidCallback? onTap;
  final bool mystery;
  @override
  Widget build(BuildContext context) {
    final current = status == null;
    final locked = status == LevelTileStatus.locked;
    final done = status == LevelTileStatus.completed;
    final colors = locked
        ? const [
            Color(0xFFDCE4FF),
            Color(0xFF98A6D5),
            Color(0xFF6577AF),
            Color(0xFF394988),
          ]
        : current
        ? const [
            Color(0xFFFFF57A),
            Color(0xFFFFC01D),
            Color(0xFFFF8310),
            Color(0xFFBD420B),
          ]
        : const [
            Color(0xFF83FFFF),
            Color(0xFF1CCAFB),
            Color(0xFF1881EC),
            Color(0xFF174CA7),
          ];
    return Semantics(
      button: !mystery,
      enabled: !locked,
      label: mystery ? '?' : LocaleKeys.game_level_title.tr(args: ['$level']),
      child: AppPressable(
        onTap: onTap,
        scale: 0.91,
        child: SizedBox(
          width: 116,
          height: 95,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              SizedBox(
                width: current ? 101 : 82,
                height: current ? 81 : 68,
                child: _Jelly(
                  colors: colors,
                  radius: 35,
                  child: Text(
                    mystery ? '?' : '$level',
                    style: AppCleanText.heavy(
                      level >= 100 ? 26 : 32,
                    ).copyWith(shadows: _outline(colors.last)),
                  ),
                ),
              ),
              if (current) ...[
                Positioned(
                  top: -6,
                  child: Assets.images.imgStar.image(width: 33, height: 33),
                ),
                const Positioned(
                  left: -5,
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
                const Positioned(
                  right: 1,
                  top: 14,
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: 15,
                    color: Colors.white,
                  ),
                ),
              ] else if (!mystery)
                Positioned(
                  right: 13,
                  bottom: 8,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.7),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: done
                            ? const [Color(0xFF96ED39), Color(0xFF099B59)]
                            : const [Color(0xFF8488C6), Color(0xFF394581)],
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x770E175D),
                          offset: Offset(0, 2),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                    child: Icon(
                      done
                          ? Icons.check_rounded
                          : locked
                          ? Icons.lock_rounded
                          : Icons.play_arrow_rounded,
                      size: done ? 21 : 15,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Jelly extends StatelessWidget {
  const _Jelly({
    required this.colors,
    required this.radius,
    required this.child,
  });
  final List<Color> colors;
  final double radius;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(4, 4, 4, 7),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, colors.first, colors[2], colors.last],
      ),
      border: Border.all(color: colors.last, width: 2),
      boxShadow: [
        BoxShadow(color: colors.last, offset: const Offset(0, 4)),
        const BoxShadow(
          color: Color(0x660E1053),
          blurRadius: 10,
          offset: Offset(0, 9),
        ),
      ],
    ),
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius - 5),
        border: Border.all(color: Colors.white38, width: 1.5),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [...colors],
          stops: const [0, 0.38, 0.85, 1],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 3,
            left: 10,
            right: 10,
            height: 13,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white54, Colors.transparent],
                ),
              ),
            ),
          ),
          Positioned(
            left: 9,
            top: 7,
            child: Transform.rotate(
              angle: -0.48,
              child: Container(
                width: 11,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white70,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    ),
  );
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onTap,
    scale: 0.94,
    child: SizedBox(
      width: 220,
      height: 70,
      child: _Jelly(
        radius: 26,
        colors: const [
          Color(0xFFE0FF61),
          Color(0xFF9CEC0B),
          Color(0xFF50BF04),
          Color(0xFF167417),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 39,
                  shadows: [
                    Shadow(color: Color(0xFF287906), offset: Offset(0, 3)),
                  ],
                ),
                Text(
                  LocaleKeys.section_select_play.tr(),
                  style: AppCleanText.heavy(28).copyWith(
                    fontWeight: FontWeight.w900,
                    shadows: _outline(const Color(0xFF267006)),
                  ),
                ),
                const SizedBox(width: 9),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
