import 'package:equatable/equatable.dart';

sealed class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => [];
}

final class SettingsStarted extends SettingsEvent {
  const SettingsStarted();
}

final class SettingsSoundToggled extends SettingsEvent {
  const SettingsSoundToggled();
}

final class SettingsMusicToggled extends SettingsEvent {
  const SettingsMusicToggled();
}

final class SettingsVibrationToggled extends SettingsEvent {
  const SettingsVibrationToggled();
}

final class SettingsPrivacyTapped extends SettingsEvent {
  const SettingsPrivacyTapped();
}

/// "Satın alımları geri yükle".
final class SettingsRestoreTapped extends SettingsEvent {
  const SettingsRestoreTapped();
}
