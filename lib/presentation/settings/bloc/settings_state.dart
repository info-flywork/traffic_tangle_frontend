import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/data/model/settings/game_settings.dart';

/// "Satın alımları geri yükle" sonucu.
enum RestoreOutcome {
  /// Reklamsız paket bulundu, yeniden açıldı.
  restored,

  /// Geri yüklenecek satın alım yok.
  nothing,

  /// Mağazaya ulaşılamadı.
  failed,
}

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
    this.restoring = false,
    this.restoreOutcome,
    this.restoreCount = 0,
  });

  final GameSettings settings;

  /// package_info_plus'tan; boşsa sürüm satırı gizlenir.
  final String version;

  /// Her "Gizlilik ve destek" dokunuşunda artar; view bağlantıyı açar.
  final int openPrivacy;

  /// Geri yükleme sürüyor (satırda yükleniyor göstergesi, çift dokunuş yok).
  final bool restoring;

  /// Son geri yüklemenin sonucu.
  final RestoreOutcome? restoreOutcome;

  /// Her biten geri yüklemede artar; view sonucu bir kez gösterir.
  final int restoreCount;

  SettingsLoaded copyWith({
    GameSettings? settings,
    String? version,
    int? openPrivacy,
    bool? restoring,
    RestoreOutcome? restoreOutcome,
    int? restoreCount,
  }) => SettingsLoaded(
    settings: settings ?? this.settings,
    version: version ?? this.version,
    openPrivacy: openPrivacy ?? this.openPrivacy,
    restoring: restoring ?? this.restoring,
    restoreOutcome: restoreOutcome ?? this.restoreOutcome,
    restoreCount: restoreCount ?? this.restoreCount,
  );

  @override
  List<Object?> get props => [
    settings,
    version,
    openPrivacy,
    restoring,
    restoreOutcome,
    restoreCount,
  ];
}
