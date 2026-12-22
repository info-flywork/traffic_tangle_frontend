import 'package:traffic_tangle/core/utils/app_clock.dart';

/// Geçiş reklamının sıklık kuralı (saf; SDK'ya bağlı değil, test edilir).
///
/// - İlk [fromLevel] − 1 bölümde reklam yok (6. bölümden itibaren).
/// - İki reklam arasında en az [everyLevels] bölüm biter.
/// - İki reklam arasında en az [gap] süre geçer.
/// - Reklamsız paket alındıysa hiç yok.
class InterstitialPacing {
  InterstitialPacing({
    DateTime Function()? now,
    this.fromLevel = 6,
    this.everyLevels = 3,
    this.gap = const Duration(minutes: 3),
  }) : _now = now ?? (() => AppClock.now());

  final DateTime Function() _now;

  /// İlk bu bölümden itibaren geçiş reklamı çıkabilir.
  final int fromLevel;

  /// İki geçiş reklamı arasında en az bu kadar bölüm biter.
  final int everyLevels;

  /// İki geçiş reklamı arasında en az bu kadar süre geçer.
  final Duration gap;

  int _levelsSince = 0;
  DateTime? _lastShownAt;

  /// Son reklamdan (ya da açılıştan) beri biten bölüm sayısı.
  int get levelsSince => _levelsSince;

  /// Bölüm bitti: sayaç ilerler; şimdi reklam gösterilebilir mi?
  /// [levelNumber]: biten bölüm; [noAds]: reklamsız paket alındı.
  bool onLevelFinished({required int levelNumber, required bool noAds}) {
    _levelsSince++;
    if (noAds || levelNumber < fromLevel) return false;
    if (_levelsSince < everyLevels) return false;
    final last = _lastShownAt;
    return last == null || _now().difference(last) >= gap;
  }

  /// Reklam gerçekten gösterildi: sayaç ve süre sıfırdan başlar. Reklam
  /// hazır değilse çağrılmaz; sıradaki bölümde yeniden denenir.
  void markShown() {
    _levelsSince = 0;
    _lastShownAt = _now();
  }
}
