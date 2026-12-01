import 'dart:async';
import 'dart:convert';

import 'package:traffic_tangle/core/managers/shared_pref_manager.dart';
import 'package:traffic_tangle/data/model/settings/game_settings.dart';

// AR-28: canlı — yerel kalıcı ayar; watchSettings her değişikliği aynı karede
// SoundManager / HapticManager ve ekranlara yayınlar.
/// Ses / müzik / titreşim ayarları (SharedPreferences, JSON).
///
/// Uçlar (ileride backend sözleşmesi): `GET|PUT /me/settings`.
class SettingsRepository {
  SettingsRepository(this._prefs);

  static const settingsKey = 'game_settings';

  final SharedPrefManager _prefs;
  final StreamController<GameSettings> _changes =
      StreamController<GameSettings>.broadcast();
  GameSettings? _cache;

  /// Şu anki ayarlar (senkron).
  GameSettings get current => _cache ??= _read();

  /// Canlı ayarlar: önce şu anki değer, sonra her değişiklik.
  Stream<GameSettings> watchSettings() async* {
    yield current;
    yield* _changes.stream;
  }

  Future<void> setSoundEffects({required bool value}) =>
      _write(current.copyWith(soundEffects: value));

  Future<void> setMusic({required bool value}) =>
      _write(current.copyWith(music: value));

  Future<void> setVibration({required bool value}) =>
      _write(current.copyWith(vibration: value));

  Future<void> _write(GameSettings next) async {
    _cache = next;
    _changes.add(next);
    await _prefs.prefs.setString(settingsKey, jsonEncode(next.toJson()));
  }

  GameSettings _read() {
    final raw = _prefs.prefs.getString(settingsKey);
    if (raw == null) return const GameSettings();
    try {
      return GameSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return const GameSettings();
    }
  }
}
