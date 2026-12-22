part of '../settings_view.dart';

class SettingsLoadedBody extends StatelessWidget {
  const SettingsLoadedBody({
    required this.state,
    required this.onSoundToggle,
    required this.onMusicToggle,
    required this.onVibrationToggle,
    required this.onLanguageTap,
    required this.onPrivacyTap,
    required this.onRestoreTap,
    this.onPrivacyOptionsTap,
    super.key,
  });

  final SettingsLoaded state;
  final VoidCallback onSoundToggle;
  final VoidCallback onMusicToggle;
  final VoidCallback onVibrationToggle;
  final VoidCallback onLanguageTap;
  final VoidCallback onPrivacyTap;
  final VoidCallback onRestoreTap;

  /// Reklam rıza ayarları; null ise satır görünmez (rıza gerekmeyen bölge).
  final VoidCallback? onPrivacyOptionsTap;

  @override
  Widget build(BuildContext context) {
    final s = state.settings;
    final top = MediaQuery.paddingOf(context).top;
    return AppCleanShell(
      active: AppTab.settings,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, top + 8, 16, 24),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Assets.images.imgTabSettings.image(width: 54, height: 54),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    LocaleKeys.settings_title.tr(),
                    style: AppCleanText.heavy(34).copyWith(
                      color: const Color(0xFFFFE052),
                      fontWeight: FontWeight.w900,
                      shadows: const [
                        Shadow(color: Color(0xFF894017), offset: Offset(0, 3)),
                        Shadow(
                          color: Color(0x990F134C),
                          blurRadius: 7,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _GroupHeading(LocaleKeys.settings_section_game.tr()),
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
                color: const Color(0xFF9850ED),
                icon: Assets.icons.icSetMusic,
                label: LocaleKeys.settings_music_label.tr(),
                toggle: s.music,
                onTap: onMusicToggle,
              ),
              _SettingsRow(
                color: const Color(0xFFFF8723),
                icon: Assets.icons.icSetHaptics,
                label: LocaleKeys.settings_vibration_label.tr(),
                toggle: s.vibration,
                onTap: onVibrationToggle,
              ),
            ],
          ),
          const SizedBox(height: 8),
          _GroupHeading(LocaleKeys.settings_section_general.tr()),
          _SettingsGroup(
            rows: [
              _SettingsRow(
                color: const Color(0xFF007AFF),
                icon: Assets.icons.icSetGlobe,
                label: LocaleKeys.settings_language_label.tr(),
                value: LocaleKeys.settings_language_value.tr(),
                onTap: onLanguageTap,
              ),
              _SettingsRow(
                color: const Color(0xFF34C759),
                icon: Assets.icons.icSetRestore,
                label: LocaleKeys.settings_restore_label.tr(),
                busy: state.restoring,
                onTap: onRestoreTap,
              ),
            ],
          ),
          const SizedBox(height: 8),
          _GroupHeading(LocaleKeys.settings_section_support.tr()),
          _SettingsGroup(
            rows: [
              _SettingsRow(
                color: const Color(0xFF039BCB),
                icon: Assets.icons.icSetHelp,
                label: LocaleKeys.settings_help_label.tr(),
                onTap: onPrivacyTap,
              ),
              _SettingsRow(
                color: const Color(0xFF5366C6),
                icon: Assets.icons.icSetPrivacy,
                label: LocaleKeys.settings_privacy_label.tr(),
                onTap: onPrivacyTap,
              ),
              if (onPrivacyOptionsTap != null)
                _SettingsRow(
                  color: const Color(0xFF7A55D8),
                  icon: Assets.icons.icSetPrivacy,
                  label: LocaleKeys.settings_privacy_options_label.tr(),
                  onTap: onPrivacyOptionsTap!,
                ),
            ],
          ),
          if (state.version.isNotEmpty) ...[
            const SizedBox(height: 22),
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

class _GroupHeading extends StatelessWidget {
  const _GroupHeading(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
    child: Text(
      title,
      style: AppCleanText.heavy(
        15,
      ).copyWith(letterSpacing: 1.1, shadows: AppCleanText.shadow),
    ),
  );
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.rows});
  final List<Widget> rows;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(23),
      border: Border.all(color: const Color(0xFF20388A), width: 1.5),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFBAF6FF), Color(0xFF53C9FF), Color(0xFF3987F7)],
        stops: [0, .17, 1],
      ),
      boxShadow: const [
        BoxShadow(color: Color(0xFF1D4099), offset: Offset(0, 4)),
        BoxShadow(
          color: Color(0x550F1457),
          offset: Offset(0, 7),
          blurRadius: 9,
        ),
      ],
    ),
    child: Material(
      color: const Color(0xFFF8FAFF),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0)
              const Divider(
                height: 1,
                indent: 64,
                endIndent: 14,
                color: Color(0xFFD2DDF4),
              ),
            row,
          ],
        ],
      ),
    ),
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.color,
    required this.icon,
    required this.label,
    required this.onTap,
    this.toggle,
    this.value,
    this.busy = false,
  });

  final Color color;
  final SvgGenImage icon;
  final String label;
  final VoidCallback onTap;
  final bool? toggle;
  final String? value;

  /// İşlem sürüyor: ok yerine yükleniyor göstergesi, dokunuş kapalı.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final dark = Color.lerp(color, const Color(0xFF191864), 0.42)!;
    return MergeSemantics(
      child: InkWell(
        onTap: busy ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            spacing: 10,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: dark, width: 1.3),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color.lerp(color, Colors.white, 0.62)!,
                      color,
                      dark,
                    ],
                    stops: const [0, .43, 1],
                  ),
                  boxShadow: [
                    BoxShadow(color: dark, offset: const Offset(0, 2)),
                    const BoxShadow(
                      color: Color(0x3024386D),
                      offset: Offset(0, 4),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      top: 2,
                      left: 6,
                      right: 6,
                      height: 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.white54, Colors.transparent],
                          ),
                        ),
                      ),
                    ),
                    Center(child: icon.svg(width: 22, height: 22)),
                  ],
                ),
              ),
              Expanded(
                child: Text(
                  label,
                  style: AppCleanText.heavy(
                    16,
                  ).copyWith(color: const Color(0xFF273965), height: 1.2),
                ),
              ),
              if (toggle != null)
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: toggle!
                            ? const Color(0xFF358E0D)
                            : const Color(0xFF707FA5),
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: CupertinoSwitch(
                    value: toggle!,
                    activeTrackColor: const Color(0xFF70CE10),
                    inactiveTrackColor: const Color(0xFFA3B0CD),
                    onChanged: (_) => onTap(),
                  ),
                )
              else ...[
                if (value != null)
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        value!,
                        style: AppCleanText.heavy(
                          15,
                        ).copyWith(color: const Color(0xFF5371AC)),
                      ),
                    ),
                  ),
                if (busy)
                  const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.6,
                      color: Color(0xFF5278C1),
                    ),
                  )
                else
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF5278C1),
                    size: 26,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
