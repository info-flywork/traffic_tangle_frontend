part of '../game_view.dart';

/// Figma Popup · Duraklatıldı: bölüm · süre, ses / müzik / titreşim
/// anahtarları, Devam Et · Yeniden Başla · Bölümden Çık.
class _PausedModal extends StatelessWidget {
  const _PausedModal({required this.state, required this.clock});

  final GameReady state;
  final LevelClockController clock;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GameBloc>();
    final level = '${state.snapshot.levelNumber}';
    return _ModalBody(
      header: AppPopupHeader(
        art: Assets.images.imgPopPause.image(fit: BoxFit.contain),
        title: LocaleKeys.game_paused_title.tr(),
        body: LocaleKeys.game_paused_body_clock.tr(
          args: [level, _TimerPill._mmss(clock.secondsLeft.value)],
        ),
      ),
      middle: const _SettingsToggles(),
      buttons: [
        AppPopupButton(
          label: LocaleKeys.game_cta_resume.tr(),
          style: AppPopupButtonStyle.game,
          onTap: () => bloc.add(const GameCardClosed()),
        ),
        AppPopupButton(
          label: LocaleKeys.game_cta_restart.tr(),
          onTap: () => bloc.add(const GameRestarted()),
        ),
        AppPopupButton(
          label: LocaleKeys.game_cta_exit_level.tr(),
          style: AppPopupButtonStyle.danger,
          onTap: () => bloc.add(const GameCityTapped()),
        ),
      ],
    );
  }
}

/// Figma Toggles: açıkken mavi, kapalıyken gri 54 px kareler.
class _SettingsToggles extends StatelessWidget {
  const _SettingsToggles();

  @override
  Widget build(BuildContext context) {
    final repo = getIt<SettingsRepository>();
    return StreamBuilder<GameSettings>(
      stream: repo.watchSettings(),
      initialData: repo.current,
      builder: (context, snap) {
        final s = snap.data ?? repo.current;
        return Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            _ToggleTile(
              icon: Assets.icons.icToggleSound,
              on: s.soundEffects,
              onTap: () => repo.setSoundEffects(value: !s.soundEffects),
            ),
            _ToggleTile(
              icon: Assets.icons.icToggleMusic,
              on: s.music,
              onTap: () => repo.setMusic(value: !s.music),
            ),
            _ToggleTile(
              icon: Assets.icons.icToggleHaptics,
              on: s.vibration,
              onTap: () => repo.setVibration(value: !s.vibration),
            ),
          ],
        );
      },
    );
  }
}

class _ToggleTile extends StatelessWidget {
  const _ToggleTile({
    required this.icon,
    required this.on,
    required this.onTap,
  });

  final SvgGenImage icon;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: on,
      button: true,
      child: AppPressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          width: 54,
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? const Color(0xFF2F7BEA) : const Color(0xFFE9E9EE),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: on ? const Color(0xFF1B55B5) : const Color(0xFFC4CEE2),
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: icon.svg(
            width: 24,
            height: 24,
            colorFilter: ColorFilter.mode(
              on ? Colors.white : const Color(0xFF8E8E93),
              BlendMode.srcIn,
            ),
          ),
        ),
      ),
    );
  }
}
