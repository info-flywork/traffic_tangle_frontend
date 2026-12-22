import 'package:traffic_tangle/data/model/progress/player_progress.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';

/// Canın o anki durumu: sayı ve bir sonraki canın gelmesine kalan süre
/// (dolu iken null).
class LivesStatus {
  const LivesStatus(this.count, this.nextIn, [this.unlimited]);
  final Duration? unlimited;

  final int count;
  final Duration? nextIn;

  bool get isFull => count >= GameConfig.maxLives;
  bool get isEmpty => count <= 0;
}

/// Can kuralı: en fazla [GameConfig.maxLives]; eksikse her
/// [GameConfig.lifeRegen] sürede bir can geri gelir.
abstract final class Lives {
  /// Geçen süreye göre yenilenmiş ilerleme (saat yeni cana göre kayar).
  static PlayerProgress refill(PlayerProgress p, DateTime now) {
    final max = GameConfig.maxLives;
    if (p.lives >= max) {
      return p.livesUpdatedAtMs == 0 ? p : p.copyWith(livesUpdatedAtMs: 0);
    }
    final regenMs = GameConfig.lifeRegen.inMilliseconds;
    final nowMs = now.millisecondsSinceEpoch;
    final start = p.livesUpdatedAtMs == 0 ? nowMs : p.livesUpdatedAtMs;
    final elapsed = nowMs - start;
    if (elapsed < 0) return p.copyWith(livesUpdatedAtMs: nowMs);
    final gained = elapsed ~/ regenMs;
    if (gained == 0) {
      return p.livesUpdatedAtMs == 0 ? p.copyWith(livesUpdatedAtMs: nowMs) : p;
    }
    final lives = p.lives + gained;
    if (lives >= max) return p.copyWith(lives: max, livesUpdatedAtMs: 0);
    return p.copyWith(lives: lives, livesUpdatedAtMs: start + gained * regenMs);
  }

  static LivesStatus status(PlayerProgress p, DateTime now) {
    final left = p.unlimitedUntil - now.millisecondsSinceEpoch;
    if (left > 0)
      return LivesStatus(
        GameConfig.maxLives,
        null,
        Duration(milliseconds: left),
      );
    final r = refill(p, now);
    if (r.lives >= GameConfig.maxLives) return LivesStatus(r.lives, null);
    final next =
        r.livesUpdatedAtMs +
        GameConfig.lifeRegen.inMilliseconds -
        now.millisecondsSinceEpoch;
    return LivesStatus(r.lives, Duration(milliseconds: next < 0 ? 0 : next));
  }

  /// Bir can düşer (yenilenme saati doluysa şimdi başlar).
  static PlayerProgress lose(PlayerProgress p, DateTime now) {
    final r = refill(p, now);
    if (p.unlimitedUntil > now.millisecondsSinceEpoch) return p;
    if (r.lives <= 0) return r;
    return r.copyWith(
      lives: r.lives - 1,
      livesUpdatedAtMs: r.lives >= GameConfig.maxLives
          ? now.millisecondsSinceEpoch
          : r.livesUpdatedAtMs,
    );
  }

  /// Bir can ekler (ödüllü reklam). Dolu ise değişmez; dolunca yenilenme
  /// saati durur.
  static PlayerProgress gain(PlayerProgress p, DateTime now) {
    final r = refill(p, now);
    if (r.lives >= GameConfig.maxLives) return r;
    final lives = r.lives + 1;
    return lives >= GameConfig.maxLives
        ? r.copyWith(lives: lives, livesUpdatedAtMs: 0)
        : r.copyWith(lives: lives);
  }

  /// Canları doldurur.
  static PlayerProgress fill(PlayerProgress p) =>
      p.copyWith(lives: GameConfig.maxLives, livesUpdatedAtMs: 0);
}
