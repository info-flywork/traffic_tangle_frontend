part of '../settings_view.dart';

mixin SettingsViewMixin on State<SettingsView> {
  SettingsBloc get _bloc => context.read<SettingsBloc>();

  void onStateChanged(BuildContext context, SettingsState state) {
    if (state is SettingsLoaded && state.openPrivacy > 0) {
      launchUrl(
        Uri.parse(StringConstants.privacyUrl),
        mode: LaunchMode.externalApplication,
      ).ignore();
    }
  }

  void onComingSoon() => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(LocaleKeys.store_coming_soon.tr())),
  );

  void onSoundToggle() => _bloc.add(const SettingsSoundToggled());

  void onMusicToggle() => _bloc.add(const SettingsMusicToggled());

  void onVibrationToggle() => _bloc.add(const SettingsVibrationToggled());

  // Uygulamanın tek dili var → cihazın uygulama dil ayarını açar.
  void onLanguageTap() => AppSettings.openAppSettings().ignore();

  void onPrivacyTap() => _bloc.add(const SettingsPrivacyTapped());

  void onRetry() => _bloc.add(const SettingsStarted());
}
