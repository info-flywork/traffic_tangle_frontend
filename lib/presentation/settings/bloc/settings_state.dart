import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/data/model/settings/game_settings.dart';

sealed class SettingsState extends Equatable {
  const SettingsState();

  @override
  List<Object?> get props => [];
}

final class SettingsLoading extends SettingsState {
  const SettingsLoading();
}

final class SettingsLoaded extends SettingsState {
  const SettingsLoaded({
    this.settings = const GameSettings(),
    this.version = '',
    this.openPrivacy = 0,
  });

  final GameSettings settings;

  /// package_info_plus'tan; boşsa sürüm satırı gizlenir.
  final String version;

  /// Her "Gizlilik ve destek" dokunuşunda artar; view bağlantıyı açar.
  final int openPrivacy;

  SettingsLoaded copyWith({
    GameSettings? settings,
    String? version,
    int? openPrivacy,
  }) => SettingsLoaded(
    settings: settings ?? this.settings,
    version: version ?? this.version,
    openPrivacy: openPrivacy ?? this.openPrivacy,
  );

  @override
  List<Object?> get props => [settings, version, openPrivacy];
}
