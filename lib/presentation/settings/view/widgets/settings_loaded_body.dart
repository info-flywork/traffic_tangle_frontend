part of '../settings_view.dart';

/// Tek pencere: başlık şeridi, kırmızı kapatma, ses / müzik / titreşim
/// kareleri, altında büyük butonlar ve sürüm.
class SettingsLoadedBody extends StatelessWidget {
  const SettingsLoadedBody({
    required this.state,
    required this.onClose,
    required this.onSoundToggle,
    required this.onMusicToggle,
    required this.onVibrationToggle,
    required this.onPrivacyTap,
    required this.onSupportTap,
    required this.onRestoreTap,
    this.onRemoveAdsTap,
    this.onPrivacyOptionsTap,
    super.key,
  });

  final SettingsLoaded state;
  final VoidCallback onClose;
  final VoidCallback onSoundToggle;
  final VoidCallback onMusicToggle;
  final VoidCallback onVibrationToggle;
  final VoidCallback onPrivacyTap;
  final VoidCallback onSupportTap;
  final VoidCallback onRestoreTap;

  /// Null ise buton görünmez (reklamlar zaten kaldırılmış).
  final VoidCallback? onRemoveAdsTap;

  /// Reklam rıza ayarları; null ise görünmez (rıza gerekmeyen bölge).
  final VoidCallback? onPrivacyOptionsTap;

  @override
  Widget build(BuildContext context) {
    final s = state.settings;
    return AppCleanShell(
      active: AppTab.settings,
      scrim: const Color(0x800A0826),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
            child: _SettingsPanel(
              title: LocaleKeys.settings_title.tr(),
              onClose: onClose,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ToggleTray(
                    children: [
                      _ToggleSquare(
                        label: LocaleKeys.settings_sound_label.tr(),
                        icon: Assets.icons.icToggleSound,
                        on: s.soundEffects,
                        onTap: onSoundToggle,
                      ),
                      _ToggleSquare(
                        label: LocaleKeys.settings_music_label.tr(),
                        icon: Assets.icons.icToggleMusic,
                        on: s.music,
                        onTap: onMusicToggle,
                      ),
                      _ToggleSquare(
                        label: LocaleKeys.settings_vibration_label.tr(),
                        icon: Assets.icons.icSetHaptics,
                        on: s.vibration,
                        onTap: onVibrationToggle,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 272),
                    child: Column(
                      spacing: 12,
                      children: [
                        _SettingsButton(
                          icon: Icons.shield_outlined,
                          label: LocaleKeys.settings_privacy_label.tr(),
                          onTap: onPrivacyTap,
                        ),
                        if (onPrivacyOptionsTap != null)
                          _SettingsButton(
                            icon: Icons.tune_rounded,
                            label: LocaleKeys.settings_privacy_options_label
                                .tr(),
                            onTap: onPrivacyOptionsTap!,
                          ),
                        _SettingsButton(
                          icon: Icons.sms_rounded,
                          label: LocaleKeys.settings_help_label.tr(),
                          onTap: onSupportTap,
                        ),
                        _SettingsButton(
                          icon: Icons.settings_backup_restore_rounded,
                          label: LocaleKeys.settings_restore_label.tr(),
                          busy: state.restoring,
                          onTap: onRestoreTap,
                        ),
                        if (onRemoveAdsTap != null)
                          _SettingsButton(
                            art: Assets.images.imgStoreNoads.image(
                              fit: BoxFit.contain,
                            ),
                            label: LocaleKeys.settings_remove_ads_label.tr(),
                            fill: const Color(0xFFBE3CFF),
                            base: const Color(0xFF6A15A8),
                            onTap: onRemoveAdsTap!,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Sürüm sonradan gelir: yer baştan ayrılır, pencere oynamaz
                  Text(
                    state.version.isEmpty
                        ? ' '
                        : LocaleKeys.settings_version_format.tr(
                            args: [state.version],
                          ),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body15Bold.copyWith(
                      fontSize: 13,
                      color: const Color(0xFF7A7FA8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mor çerçeveli açık renk pencere; başlık şeridi üst kenardan taşar.
class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({
    required this.title,
    required this.onClose,
    required this.child,
  });

  final String title;
  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 380),
    child: Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 8),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(6, 40, 6, 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: const Color(0xFF26155D), width: 2),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF8077FF), Color(0xFF5B45F2)],
                stops: [0, .2],
              ),
              boxShadow: const [
                BoxShadow(color: Color(0xFF2E1A9E), offset: Offset(0, 5)),
                BoxShadow(
                  color: Color(0x74040528),
                  offset: Offset(0, 12),
                  blurRadius: 18,
                ),
              ],
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 48, 12, 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFF7F6FF), Color(0xFFD3D1EC)],
                ),
              ),
              child: child,
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 38,
          right: 50,
          height: 78,
          child: CustomPaint(
            painter: const _BannerPainter(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    title,
                    style: AppCleanText.heavy(36).copyWith(
                      color: const Color(0xFFFFF3B0),
                      fontWeight: FontWeight.w900,
                      shadows: candyOutline(const Color(0xFF2A1A8C)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 14,
          right: 0,
          child: CandyCloseButton(onTap: onClose),
        ),
      ],
    ),
  );
}

/// Alt kenarı aşağı doğru kavisli başlık şeridi.
class _BannerPainter extends CustomPainter {
  const _BannerPainter();

  Path _shape(Rect r, double radius, double sag) => Path()
    ..moveTo(r.left + radius, r.top)
    ..lineTo(r.right - radius, r.top)
    ..quadraticBezierTo(r.right, r.top, r.right, r.top + radius)
    ..lineTo(r.right, r.bottom - sag)
    ..quadraticBezierTo(
      r.center.dx,
      r.bottom + sag,
      r.left,
      r.bottom - sag,
    )
    ..lineTo(r.left, r.top + radius)
    ..quadraticBezierTo(r.left, r.top, r.left + radius, r.top)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(1);
    final shape = _shape(rect, 16, 14);
    canvas
      ..drawPath(
        shape.shift(const Offset(0, 4)),
        Paint()
          ..color = const Color(0x662A1A8C)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..drawPath(
        shape,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7468FF), Color(0xFF5230F5)],
          ).createShader(rect),
      )
      ..drawPath(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF2E1A9E),
      )
      ..drawPath(
        _shape(rect.deflate(6), 11, 12),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0x40FFFFFF),
      );
  }

  @override
  bool shouldRepaint(_BannerPainter oldDelegate) => false;
}

/// Üç karenin arkasındaki gri zemin.
class _ToggleTray extends StatelessWidget {
  const _ToggleTray({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(9, 8, 9, 11),
    decoration: BoxDecoration(
      color: const Color(0xFFC6C5E0),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: children,
    ),
  );
}

/// Açıkken yeşil; kapalıyken gri ve üstü çizili.
class _ToggleSquare extends StatelessWidget {
  const _ToggleSquare({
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
  Widget build(BuildContext context) => Semantics(
    label: label,
    enabled: true,
    toggled: on,
    button: true,
    child: AppPressable(
      onTap: onTap,
      scale: .92,
      child: Container(
        width: 68,
        height: 68,
        padding: const EdgeInsets.all(3),
        decoration: on
            ? candyJelly(const Color(0xFF8AE007), const Color(0xFF27760C), 21)
            : candyJelly(const Color(0xFF99A3C2), const Color(0xFF56608A), 21),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white38, width: 1.4),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              icon.svg(
                width: 36,
                height: 36,
                colorFilter: ColorFilter.mode(
                  on ? Colors.white : const Color(0xFFE4E8F5),
                  BlendMode.srcIn,
                ),
              ),
              if (!on)
                Transform.rotate(
                  angle: -.78,
                  child: Container(
                    width: 48,
                    height: 7,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF4463),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.white, width: 1.5),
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

/// Solda simge, yanında yazı olan büyük buton.
class _SettingsButton extends StatelessWidget {
  const _SettingsButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.art,
    this.fill = const Color(0xFF14BCFF),
    this.base = const Color(0xFF075EB5),
    this.busy = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? art;
  final Color fill;
  final Color base;

  /// İşlem sürüyor: simge yerine yükleniyor göstergesi, dokunuş kapalı.
  final bool busy;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: AppPressable(
      onTap: busy ? null : onTap,
      scale: .95,
      child: Container(
        height: 66,
        width: double.infinity,
        padding: const EdgeInsets.all(3),
        decoration: candyJelly(fill, base, 22),
        child: Container(
          padding: const EdgeInsets.fromLTRB(9, 0, 8, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: Colors.white38, width: 1.4),
          ),
          child: Row(
            spacing: 9,
            children: [
              SizedBox.square(
                dimension: 46,
                child: Center(
                  child: busy
                      ? const SizedBox.square(
                          dimension: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 3.4,
                            color: Colors.white,
                          ),
                        )
                      : art ??
                            Icon(
                              icon,
                              size: 42,
                              color: Colors.white,
                              shadows: [
                                Shadow(color: base, offset: const Offset(0, 2)),
                              ],
                            ),
                ),
              ),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  style: AppCleanText.heavy(21).copyWith(
                    height: 1.08,
                    fontWeight: FontWeight.w900,
                    shadows: candyOutline(base),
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
