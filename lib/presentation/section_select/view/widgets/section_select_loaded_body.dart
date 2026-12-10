part of '../section_select_view.dart';

/// Figma Redesign – Clean · 02 Home: başlık + coin hapı, altıgen bölüm yolu,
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
              spacing: 8,
              children: [
                Expanded(
                  child: Text(
                    LocaleKeys.game_level_title.tr(args: ['$current']),
                    maxLines: 1,
                    style: AppCleanText.title,
                  ),
                ),
                const AppLivesPill(),
                AppCoinStatPill(
                  coins: s.coins,
                  onPlus: () => context.go(RoutePaths.store.path),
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

/// Aşağıdan yukarı altıgen bölüm yolu; açılışta oynanacak bölüm görünür.
class _LevelPath extends StatefulWidget {
  const _LevelPath({required this.state, required this.onLevelTap});

  final SectionSelectLoaded state;
  final ValueChanged<int> onLevelTap;

  @override
  State<_LevelPath> createState() => _LevelPathState();
}

class _LevelPathState extends State<_LevelPath> {
  static const double _node = 95;
  static const double _gap = 42;
  static const double _extent = _node + _gap;

  late final ScrollController _controller = ScrollController(
    initialScrollOffset: math.max(0, (widget.state.currentLevel - 2) * _extent),
  );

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
        padding: const EdgeInsets.only(top: 60),
        // Son bölümün üstünde "devamı gelecek" gizemli düğüm.
        itemCount: s.totalLevels + 1,
        itemBuilder: (context, i) {
          final level = i + 1;
          if (level > s.totalLevels) return const _MysteryNode();
          final status = level == current ? null : s.statusOf(level);
          return Stack(
            alignment: Alignment.topCenter,
            // Parıltı ve bağlantı öğe sınırında kesilmesin.
            clipBehavior: Clip.none,
            children: [
              // Bu düğümden yukarıdakine giden bağlantı; üstteki düğüm sonra
              // boyandığından ucu onun altında kalır (kesik görünmez).
              Positioned(
                top: -_gap - 12,
                height: _gap + 12 + _node / 2,
                child: Container(
                  width: 14,
                  color: level < current
                      ? Colors.white
                      : const Color(0x8C29146B),
                ),
              ),
              _LevelNode(
                level: level,
                status: status,
                onTap: () => widget.onLevelTap(level),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Figma LevelNode (Done / Current / Locked): 80×95 altıgen + numara.
class _LevelNode extends StatelessWidget {
  const _LevelNode({
    required this.level,
    required this.status,
    required this.onTap,
  });

  final int level;

  /// null: oynanacak (current).
  final LevelTileStatus? status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locked = status == LevelTileStatus.locked;
    final hex = switch (status) {
      null => Assets.icons.icLevelCurrent,
      LevelTileStatus.locked => Assets.icons.icLevelLocked,
      _ => Assets.icons.icLevelDone,
    };
    return Semantics(
      button: true,
      label: LocaleKeys.game_level_title.tr(args: ['$level']),
      child: AppPressable(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: status == null
                ? const [BoxShadow(color: Color(0xE659D9FF), blurRadius: 22)]
                : const [
                    BoxShadow(
                      color: Color(0x400D0D4D),
                      offset: Offset(0, 6),
                      blurRadius: 10,
                    ),
                  ],
          ),
          child: SizedBox(
            width: 80,
            height: 95,
            child: Stack(
              children: [
                Positioned.fill(child: hex.svg(fit: BoxFit.fill)),
                Positioned.fill(
                  bottom: 7,
                  child: Center(
                    child: Text(
                      '$level',
                      style: AppCleanText.heavy(level >= 100 ? 26 : 30)
                          .copyWith(
                            color: locked
                                ? const Color(0xFF5C616B)
                                : Colors.white,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 200. bölümün ardındaki gizem: soru işaretli kilitli altıgen + "Yakında".
class _MysteryNode extends StatelessWidget {
  const _MysteryNode();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Opacity(
          opacity: 0.85,
          child: SizedBox(
            width: 80,
            height: 95,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Assets.icons.icLevelLocked.svg(fit: BoxFit.fill),
                ),
                Positioned.fill(
                  bottom: 7,
                  child: Center(
                    child: Text(
                      '?',
                      style: AppCleanText.heavy(
                        40,
                      ).copyWith(color: const Color(0xFF5C616B)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Text(
          LocaleKeys.store_coming_soon.tr(),
          style: AppCleanText.heavy(14),
        ),
      ],
    );
  }
}

/// Figma Button/Game: 150×64 sarı "Oyna".
class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onTap: onTap,
      child: Container(
        width: 150,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFFFC531),
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              offset: Offset(0, 10),
              blurRadius: 16,
            ),
            BoxShadow(color: Color(0xFFD98C0D), offset: Offset(0, 5)),
          ],
        ),
        child: Text(
          LocaleKeys.section_select_play.tr(),
          style: AppCleanText.heavy(24).copyWith(
            shadows: const [
              Shadow(color: Color(0x40000000), offset: Offset(0, 1)),
            ],
          ),
        ),
      ),
    );
  }
}
