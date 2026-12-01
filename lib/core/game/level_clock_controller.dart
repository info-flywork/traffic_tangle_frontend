import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:traffic_tangle/domain/game/game_events.dart';
import 'package:traffic_tangle/domain/game/game_session.dart';

/// Sıra tabanlı oyunda tek gerçek zamanlı parça: bölümün geri sayımı.
/// Ticker oturumun saatini ilerletir, HUD'a [secondsLeft] / [fraction] /
/// [frozen] ValueNotifier'larıyla gider (BLoC'a kare kare state girmez).
/// Saat olayları (LowTime, FreezeEnded, TimeUp) [onEvents] ile BLoC'a.
///
/// Kurucuda başlamaz: [start] / [stop] açıkça çağrılır. Testte ve golden'da
/// Ticker yerine [debugAdvance].
class LevelClockController extends ChangeNotifier {
  LevelClockController({required TickerProvider vsync, this.onEvents}) {
    _ticker = vsync.createTicker(_onTick);
  }

  /// Bir karede en çok ilerleme (sn) — takılmada süre sıçramaz.
  static const double maxStep = 1 / 30;

  late final Ticker _ticker;
  Duration _last = Duration.zero;
  GameSession? _session;

  /// Saat olayları (TimeUp gelince kontrolcü kendini durdurur).
  void Function(List<GameEvent> events)? onEvents;

  /// HUD metni için kalan tam saniye (yukarı yuvarlanır: "01:24").
  final ValueNotifier<int> secondsLeft = ValueNotifier<int>(0);

  /// Süre çubuğu doluluğu (0–1).
  final ValueNotifier<double> fraction = ValueNotifier<double>(1);

  /// Süreyi Dondur etkin (saat ikonu mavi parlar).
  final ValueNotifier<bool> frozen = ValueNotifier<bool>(false);

  bool get isRunning => _ticker.isActive;

  GameSession? get session => _session;

  /// Yeni / sıfırlanan / kayıttan yüklenen oturumu bağlar (durur).
  void attach(GameSession session) {
    stop();
    _session = session;
    sync();
  }

  /// Sayaç akar (intro kapanıp ilk dokunuşta, duraklatmadan dönüşte).
  void start() {
    final session = _session;
    if (session == null || !session.isPlaying || _ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
    notifyListeners();
  }

  /// Sayaç durur (duraklat, modal kart, arka plan, bölüm sonu).
  void stop() {
    if (!_ticker.isActive) return;
    _ticker.stop();
    notifyListeners();
  }

  /// [stop] ile aynı; aşama makinesinde okunurluk için.
  void pause() => stop();

  /// Oturum dışarıdan değişti (+15 sn, dondurma): HUD değerlerini tazeler.
  void sync() {
    final clock = _session?.clock;
    if (clock == null) return;
    secondsLeft.value = clock.remaining.ceil();
    fraction.value = clock.fraction;
    frozen.value = clock.isFrozen;
  }

  /// Test / golden: Ticker olmadan [seconds] ilerletir (1/60 adımlarla).
  @visibleForTesting
  void debugAdvance(double seconds) {
    var left = seconds;
    while (left > 0) {
      final dt = left < 1 / 60 ? left : 1 / 60;
      _advance(dt);
      left -= dt;
    }
  }

  void _onTick(Duration elapsed) {
    final dt =
        (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = elapsed;
    _advance(dt > maxStep ? maxStep : dt);
  }

  void _advance(double dt) {
    final session = _session;
    if (session == null) return;
    final events = session.advanceTime(dt);
    sync();
    if (events.isEmpty) return;
    if (events.any((e) => e is TimeUp)) stop();
    onEvents?.call(events);
  }

  @override
  void dispose() {
    _ticker.dispose();
    secondsLeft.dispose();
    fraction.dispose();
    frozen.dispose();
    super.dispose();
  }
}
