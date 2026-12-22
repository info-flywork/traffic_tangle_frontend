part of '../settings_view.dart';

mixin SettingsViewMixin on State<SettingsView> {
  SettingsBloc get _bloc => context.read<SettingsBloc>();

  /// Gösterilen son geri yükleme sonucu (her sonuç bir kez).
  int _restoreSeen = 0;

  void onStateChanged(BuildContext context, SettingsState state) {
    if (state is SettingsLoaded && state.openPrivacy > 0) {
      launchUrl(
        Uri.parse(StringConstants.privacyUrl),
        mode: LaunchMode.externalApplication,
      ).ignore();
    }
    if (state is SettingsLoaded && state.restoreCount != _restoreSeen) {
      _restoreSeen = state.restoreCount;
      final (text, type) = switch (state.restoreOutcome) {
        RestoreOutcome.restored => (
          LocaleKeys.settings_restore_success,
          SnackBarType.success,
        ),
        RestoreOutcome.nothing || null => (
          LocaleKeys.settings_restore_nothing,
          SnackBarType.info,
        ),
        RestoreOutcome.failed => (
          LocaleKeys.settings_restore_failed,
          SnackBarType.failure,
        ),
      };
      AppSnackbar.show(context: context, text: text.tr(), type: type);
    }
  }

  void onRestoreTap() => _bloc.add(const SettingsRestoreTapped());

  /// Reklam rızasını sonradan değiştirme (AB / İngiltere / İsviçre).
  void onPrivacyOptionsTap() => AppAds.instance.showPrivacyOptions().ignore();

  void onSoundToggle() => _bloc.add(const SettingsSoundToggled());

  void onMusicToggle() => _bloc.add(const SettingsMusicToggled());

  void onVibrationToggle() => _bloc.add(const SettingsVibrationToggled());

  // Uygulamanın tek dili var → cihazın uygulama dil ayarını açar.
  void onLanguageTap() => AppSettings.openAppSettings().ignore();

  void onPrivacyTap() => _bloc.add(const SettingsPrivacyTapped());

  void onRetry() => _bloc.add(const SettingsStarted());
}
