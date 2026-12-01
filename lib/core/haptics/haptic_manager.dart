import 'dart:async';

import 'package:flutter/services.dart';
import 'package:traffic_tangle/data/model/settings/game_settings.dart';

/// "Titreşim" ayarına uyan dokunsal geri bildirim ([applySettings] /
/// [bindSettings]; varsayılan kapalı — GameSettings).
class HapticManager {
  HapticManager();

  StreamSubscription<GameSettings>? _settingsSub;
  bool _enabled = const GameSettings().vibration;

  bool get enabled => _enabled;

  void applySettings(GameSettings settings) => _enabled = settings.vibration;

  void bindSettings(Stream<GameSettings> settings) {
    unawaited(_settingsSub?.cancel());
    _settingsSub = settings.listen(applySettings);
  }

  /// Araç oturdu, coin.
  void light() => _run(HapticFeedback.lightImpact);

  /// Araç çıktı, kapı açıldı.
  void medium() => _run(HapticFeedback.mediumImpact);

  /// Yanlış / kilitli kapı, süre bitti.
  void heavy() => _run(HapticFeedback.heavyImpact);

  /// Sürüklemede hücre değişimi.
  void selection() => _run(HapticFeedback.selectionClick);

  void _run(Future<void> Function() feedback) {
    if (!_enabled) return;
    unawaited(feedback());
  }
}
