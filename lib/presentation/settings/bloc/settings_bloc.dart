import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:traffic_tangle/core/ads/no_ads_store.dart';
import 'package:traffic_tangle/core/purchases/purchase_service.dart';
import 'package:traffic_tangle/data/repository/settings_repository.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_event.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_state.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc(
    this._repo, {
    Future<String> Function()? versionLoader,
    this._purchases,
    this._noAds,
  }) : _versionLoader = versionLoader ?? _packageVersion,
       super(const SettingsLoading()) {
    on<SettingsStarted>(_onStarted);
    on<SettingsSoundToggled>(_onSoundToggled);
    on<SettingsMusicToggled>(_onMusicToggled);
    on<SettingsVibrationToggled>(_onVibrationToggled);
    on<SettingsPrivacyTapped>(_onPrivacyTapped);
    on<SettingsRestoreTapped>(_onRestoreTapped);
  }

  final SettingsRepository _repo;
  final Future<String> Function() _versionLoader;
  final PurchaseService? _purchases;
  final NoAdsStore? _noAds;

  static Future<String> _packageVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  SettingsLoaded get _loaded {
    final s = state;
    return s is SettingsLoaded ? s : const SettingsLoaded();
  }

  Future<void> _onStarted(
    SettingsStarted event,
    Emitter<SettingsState> emit,
  ) async {
    emit(SettingsLoaded(settings: _repo.current));
    String version;
    try {
      version = await _versionLoader();
    } on Object {
      version = '';
    }
    if (version.isNotEmpty) emit(_loaded.copyWith(version: version));
    await emit.forEach(
      _repo.watchSettings(),
      onData: (s) => _loaded.copyWith(settings: s),
    );
  }

  // İyimser: önce state, sonra repository (yayın zaten aynı değeri taşır).
  Future<void> _onSoundToggled(
    SettingsSoundToggled event,
    Emitter<SettingsState> emit,
  ) async {
    final value = !_loaded.settings.soundEffects;
    emit(
      _loaded.copyWith(
        settings: _loaded.settings.copyWith(soundEffects: value),
      ),
    );
    await _repo.setSoundEffects(value: value);
  }

  Future<void> _onMusicToggled(
    SettingsMusicToggled event,
    Emitter<SettingsState> emit,
  ) async {
    final value = !_loaded.settings.music;
    emit(_loaded.copyWith(settings: _loaded.settings.copyWith(music: value)));
    await _repo.setMusic(value: value);
  }

  Future<void> _onVibrationToggled(
    SettingsVibrationToggled event,
    Emitter<SettingsState> emit,
  ) async {
    final value = !_loaded.settings.vibration;
    emit(
      _loaded.copyWith(settings: _loaded.settings.copyWith(vibration: value)),
    );
    await _repo.setVibration(value: value);
  }

  Future<void> _onPrivacyTapped(
    SettingsPrivacyTapped event,
    Emitter<SettingsState> emit,
  ) async {
    emit(_loaded.copyWith(openPrivacy: _loaded.openPrivacy + 1));
  }

  /// Satın alımları mağazadan geri yükler; reklamsız paket varsa bayrak
  /// yeniden açılır.
  Future<void> _onRestoreTapped(
    SettingsRestoreTapped event,
    Emitter<SettingsState> emit,
  ) async {
    final purchases = _purchases;
    if (_loaded.restoring || purchases == null) return;
    emit(_loaded.copyWith(restoring: true));
    RestoreOutcome outcome;
    try {
      final owned = await purchases.restoreProducts();
      final noAds = await _noAds?.applyOwnedProducts(owned) ?? false;
      outcome = noAds ? RestoreOutcome.restored : RestoreOutcome.nothing;
    } on Object {
      outcome = RestoreOutcome.failed;
    }
    emit(
      _loaded.copyWith(
        restoring: false,
        restoreOutcome: outcome,
        restoreCount: _loaded.restoreCount + 1,
      ),
    );
  }
}
