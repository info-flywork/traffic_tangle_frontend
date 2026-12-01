import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/game/game_events.dart';

/// Bölümün geri sayımı. Saf Dart: zaman dışarıdan gelir ([advance]); Ticker
/// `core/game/level_clock_controller.dart`'ta.
class LevelClock {
  LevelClock(double limitSeconds)
    : remaining = limitSeconds,
      total = limitSeconds;

  /// Kalan süre (sn).
  double remaining;

  /// Süre çubuğunun paydası (başlangıç + satın alınan süre).
  double total;

  /// Dondurmanın kalan süresi (sn); > 0 iken sayaç durur.
  double frozenFor = 0;

  bool _lowWarned = false;

  bool get isFrozen => frozenFor > 0;

  /// Kayan nokta artığı (1/60 adımların toplamı) bitmiş sayılır.
  static const double _epsilon = 1e-6;

  bool get isUp => remaining <= _epsilon;

  /// Çubuk doluluğu (0–1).
  double get fraction => total <= 0 ? 0 : (remaining / total).clamp(0, 1);

  /// Saniyeyi ilerletir; dondurma önce tükenir.
  List<GameEvent> advance(double dt) {
    if (dt <= 0 || isUp) return const [];
    final events = <GameEvent>[];
    var left = dt;
    if (frozenFor > 0) {
      final used = left < frozenFor ? left : frozenFor;
      frozenFor -= used;
      left -= used;
      if (frozenFor <= _epsilon) {
        frozenFor = 0;
        events.add(const FreezeEnded());
      }
    }
    if (left > 0) {
      remaining = (remaining - left).clamp(0, double.infinity);
      if (remaining <= _epsilon) remaining = 0;
      if (!_lowWarned &&
          remaining > 0 &&
          remaining <= GameConfig.lowTimeSeconds) {
        _lowWarned = true;
        events.add(LowTime(remaining));
      }
    }
    return events;
  }

  /// Süreyi Dondur (üst üste kullanım eklenir).
  void freeze(double seconds) => frozenFor += seconds;

  /// Satın alınan süre ("+15 saniye").
  void addTime(double seconds) {
    remaining += seconds;
    total = remaining > total ? remaining : total;
    if (remaining > GameConfig.lowTimeSeconds) _lowWarned = false;
  }

  Map<String, dynamic> toJson() => {
    'remaining': remaining,
    'total': total,
    'frozen': frozenFor,
    'low_warned': _lowWarned,
  };

  void restore(Map<String, dynamic> json) {
    remaining = (json['remaining'] as num).toDouble();
    total = (json['total'] as num).toDouble();
    frozenFor = (json['frozen'] as num).toDouble();
    _lowWarned = json['low_warned'] as bool? ?? false;
  }
}
