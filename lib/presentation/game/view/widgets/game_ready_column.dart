part of '../game_view.dart';

/// Hazır oyun ekranının dikey içeriği: üst satır, HUD, renk / bant, tahta,
/// araç çubuğu.
class _ReadyColumn extends StatelessWidget {
  const _ReadyColumn({required this.state, required this.clock});

  final GameReady state;
  final LevelClockController clock;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GameBloc>();
    final s = state;
    final timeout = s.phase == GamePhase.outOfTime;
    final playing = _toolsActive(s);
    return Column(
      children: [
        if (!timeout) ...[
          GameGoalPanel(
            clock: clock,
            levelNumber: s.snapshot.levelNumber,
            onPause: () => bloc.add(const GamePauseTapped()),
            onRestart: playing && !s.isTutorial
                ? () => bloc.add(const GameResetTapped())
                : null,
          ),
          SizedBox(height: s.isTutorial ? 12 : 20),
          SizedBox(
            // Öğretici kartı iki satır açıklama taşır.
            height: s.isTutorial ? 92 : 64,
            child: Center(child: _Instruction(state: s)),
          ),
          SizedBox(height: s.isTutorial ? 12 : 20),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: _UrgentBoardGlow(
                clock: clock,
                active: s.phase == GamePhase.playing,
                child: GameBoardArea(state: s),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (s.isTutorial) ...[
            GameSkipRow(
              last: s.tutorialStep >= 3,
              onSkip: () => bloc.add(const GameTutorialSkipped()),
            ),
            const SizedBox(height: 16),
          ],
          GameToolBar(state: s),
        ] else
          const Spacer(),
      ],
    );
  }
}

/// Figma Talimat balonu: bölümün kuralı; yeni kural / engelde ! rozeti.
class _Instruction extends StatelessWidget {
  const _Instruction({required this.state});

  final GameReady state;

  static (String, bool) _textFor(GameReady s) {
    final features = s.level.features;
    if (features.contains(LevelFeature.frozenCars)) {
      return (LocaleKeys.game_frozen_body.tr(), true);
    }
    // Kilitli kapı: "Yeşil kapı, 2 mavi araç çıkınca açılır." (Figma A)
    final locked = s.level.gates.where((g) => g.lock != null).firstOrNull;
    if (locked != null) {
      final lock = locked.lock!;
      return (
        LocaleKeys.game_locked_message.tr(
          args: [
            _cap(_colorWord(locked.color)),
            '${lock.count}',
            _colorWord(lock.color),
          ],
        ),
        true,
      );
    }
    if (features.contains(LevelFeature.twoColor)) {
      return (LocaleKeys.game_two_color_body.tr(), true);
    }
    if (features.contains(LevelFeature.blocks)) {
      return (LocaleKeys.game_blocks_body.tr(), true);
    }
    if (features.contains(LevelFeature.bigBoard)) {
      return (
        LocaleKeys.game_big_board_body.tr(
          args: [
            '${s.level.rows}',
            '${s.level.rows}',
            '${s.snapshot.cars.length}',
          ],
        ),
        true,
      );
    }
    if (features.contains(LevelFeature.newLayout)) {
      return (LocaleKeys.game_new_layout_body.tr(), true);
    }
    return (LocaleKeys.game_intro_body.tr(), false);
  }

  @override
  Widget build(BuildContext context) {
    // Bildirimler (ipucu, yanlış kapı, çubuk…) balonun içinde gösterilir;
    // yoksa bölümün kuralı.
    if (state.isTutorial && state.notice == null && !state.isModal) {
      final step = state.tutorialStep.clamp(1, 3);
      return AnimatedSwitcher(
        duration: AppMotion.fast,
        child: _TutorialCard(key: ValueKey(step), step: step),
      );
    }
    final band = state.isModal ? null : _bandFor(state);
    final (rule, ruleNew) = _textFor(state);
    final error = band?.error ?? false;
    final text = band == null ? rule : [band.title, ?band.body].join('\n');
    final isNew = band == null && ruleNew;
    return AnimatedSwitcher(
      duration: AppMotion.fast,
      child: KeyedSubtree(
        key: ValueKey(text),
        child: _balloon(text, isNew: isNew, error: error),
      ),
    );
  }

  /// Figma InfoBanner: koyu hap, renkli nokta + 15 px metin.
  Widget _balloon(String text, {required bool isNew, required bool error}) {
    final dot = error
        ? const Color(0xFFE8463A)
        : isNew
        ? const Color(0xFFFFC531)
        : const Color(0xFF3CC23A);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 398),
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 5, 12, 5),
        decoration: BoxDecoration(
          color: const Color(0xFF181E3E),
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [
            BoxShadow(color: Color(0xFF080C1E), offset: Offset(0, 3)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: dot,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
            Flexible(
              child: Text(
                text,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.body15Bold.copyWith(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 20 / 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Figma öğretici kartı: mavi kart, başlık + açıklama, sağda ADIM n/3.
class _TutorialCard extends StatelessWidget {
  const _TutorialCard({required this.step, super.key});

  final int step;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 398),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF4F9BFF), Color(0xFF2F7BEA)],
          ),
          boxShadow: const [
            BoxShadow(color: Color(0xFF1C55C2), offset: Offset(0, 4)),
          ],
        ),
        child: Row(
          spacing: 10,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  Text(
                    'game.tutorial_${step}_title'.tr(),
                    style: AppTextStyles.title18ExtraBold.copyWith(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    'game.tutorial_${step}_body'.tr(),
                    style: AppTextStyles.caption13SemiBold.copyWith(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 12,
                      height: 15 / 12,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 48,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: [
                  Text(
                    LocaleKeys.game_step_label.tr().toUpperCase(),
                    style: AppTextStyles.caption13SemiBold.copyWith(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 9,
                    ),
                  ),
                  Text(
                    '$step/3',
                    style: AppTextStyles.title18ExtraBold.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 3,
                    children: [
                      for (var i = 1; i <= 3; i++)
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(
                              alpha: i <= step ? 1 : 0.4,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
