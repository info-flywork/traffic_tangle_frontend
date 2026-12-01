part of '../settings_view.dart';

/// Figma Redesign – Clean · 05 Settings: OYUN / GENEL / DESTEK grupları,
/// sürüm satırı, alt sekme çubuğu.
class SettingsLoadedBody extends StatelessWidget {
  const SettingsLoadedBody({
    required this.state,
    required this.onSoundToggle,
    required this.onMusicToggle,
    required this.onVibrationToggle,
    required this.onLanguageTap,
    required this.onPrivacyTap,
    required this.onComingSoon,
    super.key,
  });

  final SettingsLoaded state;
  final VoidCallback onSoundToggle;
  final VoidCallback onMusicToggle;
  final VoidCallback onVibrationToggle;
  final VoidCallback onLanguageTap;
  final VoidCallback onPrivacyTap;
  final VoidCallback onComingSoon;

  @override
  Widget build(BuildContext context) {
    final s = state.settings;
    final top = MediaQuery.paddingOf(context).top;
    return AppCleanShell(
      active: AppTab.settings,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, top + 8, 16, 24),
        children: [
          Text(LocaleKeys.settings_title.tr(), style: AppCleanText.title),
          const SizedBox(height: 8),
          AppSectionHeader(LocaleKeys.settings_section_game.tr()),
          _SettingsGroup(
            rows: [
              _SettingsRow(
                color: const Color(0xFFFF2D55),
                icon: Assets.icons.icSetSound,
                label: LocaleKeys.settings_sound_label.tr(),
                toggle: s.soundEffects,
                onTap: onSoundToggle,
              ),
              _SettingsRow(
                color: const Color(0xFFFF3B30),
                icon: Assets.icons.icSetMusic,
                label: LocaleKeys.settings_music_label.tr(),
                toggle: s.music,
                onTap: onMusicToggle,
              ),
              _SettingsRow(
                color: const Color(0xFFAF52DE),
                icon: Assets.icons.icSetHaptics,
                label: LocaleKeys.settings_vibration_label.tr(),
                toggle: s.vibration,
                onTap: onVibrationToggle,
              ),
            ],
          ),
          const SizedBox(height: 8),
          AppSectionHeader(LocaleKeys.settings_section_general.tr()),
          _SettingsGroup(
            rows: [
              _SettingsRow(
                color: const Color(0xFF007AFF),
                icon: Assets.icons.icSetGlobe,
                label: LocaleKeys.settings_language_label.tr(),
                value: LocaleKeys.settings_language_value.tr(),
                onTap: onLanguageTap,
              ),
              // Reklam şimdilik yok; reklam gelince geri açılacak.
              // _SettingsRow(
              //   color: const Color(0xFFFF3B30),
              //   icon: Assets.icons.icSetNoads,
              //   label: LocaleKeys.settings_remove_ads_label.tr(),
              //   onTap: onComingSoon,
              // ),
              _SettingsRow(
                color: const Color(0xFF34C759),
                icon: Assets.icons.icSetRestore,
                label: LocaleKeys.settings_restore_label.tr(),
                onTap: onComingSoon,
              ),
            ],
          ),
          const SizedBox(height: 8),
          AppSectionHeader(LocaleKeys.settings_section_support.tr()),
          _SettingsGroup(
            rows: [
              _SettingsRow(
                color: const Color(0xFF5AC8FA),
                icon: Assets.icons.icSetHelp,
                label: LocaleKeys.settings_help_label.tr(),
                onTap: onPrivacyTap,
              ),
              _SettingsRow(
                color: const Color(0xFF8E8E93),
                icon: Assets.icons.icSetPrivacy,
                label: LocaleKeys.settings_privacy_label.tr(),
                onTap: onPrivacyTap,
              ),
            ],
          ),
          if (state.version.isNotEmpty) ...[
            const SizedBox(height: 32),
            Opacity(
              opacity: 0.7,
              child: Text(
                LocaleKeys.settings_version_format.tr(args: [state.version]),
                textAlign: TextAlign.center,
                style: AppTextStyles.body15Bold.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Figma Group: beyaz kart, satırlar arasında ayraç.
class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: appCleanCardDecoration,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            for (final (i, r) in rows.indexed) ...[
              if (i > 0)
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFE5E5EA),
                ),
              r,
            ],
          ],
        ),
      ),
    );
  }
}

/// Figma SettingsRow: 32 px renkli ikon karosu, etiket, sağda anahtar /
/// değer + ok.
class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.color,
    required this.icon,
    required this.label,
    required this.onTap,
    this.toggle,
    this.value,
  });

  final Color color;
  final SvgGenImage icon;
  final String label;
  final VoidCallback onTap;
  final bool? toggle;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              spacing: 12,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: icon.svg(width: 18, height: 18),
                ),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body15Bold.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1C1C1E),
                    ),
                  ),
                ),
                if (toggle != null)
                  CupertinoSwitch(
                    value: toggle!,
                    activeTrackColor: const Color(0xFF34C759),
                    onChanged: (_) => onTap(),
                  )
                else ...[
                  if (value != null)
                    Text(
                      value!,
                      style: AppTextStyles.body15Bold.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF8E8E93),
                      ),
                    ),
                  Assets.icons.icSetChevron.svg(width: 7, height: 12),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
