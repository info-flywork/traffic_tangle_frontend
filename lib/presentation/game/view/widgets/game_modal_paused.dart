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
      header: CandyHeader(
        art: Assets.images.imgPopPause.image(fit: BoxFit.contain),
        title: LocaleKeys.game_paused_title.tr(),
        body: LocaleKeys.game_paused_body_clock.tr(
          args: [level, _TimerPill._mmss(clock.secondsLeft.value)],
        ),
      ),
      middle: const _SettingsToggles(),
      buttons: [
        CandyButton(
          label: LocaleKeys.game_cta_resume.tr(),
          style: AppPopupButtonStyle.game,
          onTap: () => bloc.add(const GameCardClosed()),
        ),
        CandyButton(
          label: LocaleKeys.game_cta_restart.tr(),
          onTap: () => bloc.add(const GameRestarted()),
        ),
        CandyButton(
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
              label: LocaleKeys.settings_sound_label.tr(),
              icon: Assets.icons.icToggleSound,
              on: s.soundEffects,
              onTap: () => repo.setSoundEffects(value: !s.soundEffects),
            ),
            _ToggleTile(
              label: LocaleKeys.settings_music_label.tr(),
              icon: Assets.icons.icToggleMusic,
              on: s.music,
              onTap: () => repo.setMusic(value: !s.music),
            ),
            _ToggleTile(
              label: LocaleKeys.settings_vibration_label.tr(),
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
    required this.label,
    required this.icon,
    required this.on,
    required this.onTap,
  });

  final String label;
  final SvgGenImage icon;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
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
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: on
                  ? const [
                      Color(0xFFB5FBFF),
                      Color(0xFF20C6FF),
                      Color(0xFF1464F5),
                    ]
                  : const [
                      Color(0xFFCDD8ED),
                      Color(0xFF8390B9),
                      Color(0xFF505D88),
                    ],
            ),
            border: Border.all(
              color: on ? const Color(0xFF84EDFF) : const Color(0xFFA7B6D4),
              width: 2,
            ),
            borderRadius: BorderRadius.circular(17),
            boxShadow: const [
              BoxShadow(color: Color(0xFF192574), offset: Offset(0, 4)),
            ],
          ),
          child: icon.svg(
            width: 24,
            height: 24,
            colorFilter: ColorFilter.mode(
              on ? Colors.white : const Color(0xFFDBE2F4),
              BlendMode.srcIn,
            ),
          ),
        ),
      ),
    );
  }
}
