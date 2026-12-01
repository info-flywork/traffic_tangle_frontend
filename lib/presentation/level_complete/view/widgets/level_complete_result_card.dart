part of '../level_complete_view.dart';

/// Figma Popup · Bölüm Tamamlandı: oyun arka planı üstünde koyu örtü,
/// üç yıldız, "Harika!", ödül hapı, Devam Et (sıradaki bölüm).
/// Dünya / final sonucu aynı kartı kendi başlığıyla kullanır.
class LevelCompleteResultCard extends StatelessWidget {
  const LevelCompleteResultCard({
    required this.result,
    required this.previousBalance,
    required this.actionsEnabled,
    this.onEntranceEnd,
    super.key,
  });

  final LevelResult result;
  final int previousBalance;
  final bool actionsEnabled;
  final VoidCallback? onEntranceEnd;

  @override
  Widget build(BuildContext context) {
    final r = result;
    final world = (r.levelNumber / GameConfig.levelsPerWorld).floor();
    final (title, body, reward) = switch (r.kind) {
      ResultKind.level => (
        LocaleKeys.level_complete_great.tr(),
        LocaleKeys.level_complete_level_done.tr(args: ['${r.levelNumber}']),
        r.coinsEarned,
      ),
      ResultKind.world => (
        LocaleKeys.world_complete_title.tr(args: ['$world']),
        LocaleKeys.world_complete_body.tr(
          args: ['${GameConfig.levelsPerWorld}', r.nextWorldName ?? ''],
        ),
        r.worldBonus,
      ),
      ResultKind.finale => (
        LocaleKeys.final_200_title.tr(),
        LocaleKeys.final_200_body.tr(),
        r.finaleBonus,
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
        children: [
          Positioned.fill(
            child: worldBackground(
              r.kind == ResultKind.world ? r.levelNumber + 1 : r.levelNumber,
            ).image(fit: BoxFit.cover),
          ),
          const Positioned.fill(
            child: ColoredBox(color: Color(0x990A0826)),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.85, end: 1),
                duration: AppMotion.of(context, AppMotion.medium),
                curve: Curves.easeOutBack,
                onEnd: onEntranceEnd,
                builder: (context, s, child) =>
                    Transform.scale(scale: s, child: child),
                child: AppPopupCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 16,
                    children: [
                      AppPopupHeader(
                        art: const _ThreeStars(),
                        title: title,
                        body: body,
                      ),
                      if (reward > 0) _RewardPill(reward: reward),
                      IgnorePointer(
                        ignoring: !actionsEnabled,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 14,
                          children: [
                            AppPopupButton(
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
    Widget star(double size) =>
        Assets.images.imgPopStar.image(width: size, height: size);
    return OverflowBox(
      maxWidth: 300,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Transform.translate(offset: const Offset(18, -4), child: star(92)),
          Transform.translate(offset: const Offset(0, -26), child: star(116)),
          Transform.translate(offset: const Offset(-18, -4), child: star(92)),
        ],
      ),
    );
  }
}

/// "+50" hapı: açık gri zemin, coin + değer.
class _RewardPill extends StatelessWidget {
  const _RewardPill({required this.reward});

  final int reward;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 16, 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF2F8),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Assets.images.imgCoin.image(width: 28, height: 28),
          Text(
            '+$reward',
            style: AppTextStyles.title24ExtraBold.copyWith(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1C1C1E),
            ),
          ),
        ],
      ),
    );
  }
}
