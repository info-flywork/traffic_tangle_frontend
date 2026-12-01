import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/domain/game/level.dart';

/// Motorun ürettiği olaylar — dönüş değeri olarak gelir; BLoC, ses ve
/// titreşim bunlara tepki verir. Motor ses / BLoC bilmez.
sealed class GameEvent extends Equatable {
  const GameEvent();

  @override
  List<Object?> get props => [];
}

/// Neden hamle yapılamadı.
enum RejectReason {
  /// Araç yok ya da tahtadan çıkmış.
  unknownCar,

  /// Araç donmuş, kıpırdamaz.
  frozen,

  /// Yol kapalı (başka araç / duvar), araç yerinden oynamadı.
  blocked,

  /// Oyun bitti ya da duraklatıldı (oturum oyunda değil).
  notPlaying,

  /// Öğreticide yalnızca gösterilen araç sürüklenebilir.
  tutorialLocked,

  /// Renk kutusu: o renkte (donmamış) araç yok.
  noTarget,
}

/// Hamle yapılmadı; durum değişmedi.
final class MoveRejected extends GameEvent {
  const MoveRejected(this.car, this.reason);

  final int? car;
  final RejectReason reason;

  @override
  List<Object?> get props => [car, reason];
}

/// Araç [cells] hücre kaydı (her yeni hücre 1 hamle).
final class CarMoved extends GameEvent {
  const CarMoved(this.car, this.cells);

  final int car;

  /// İşaretli kayma (+ sağ / aşağı).
  final int cells;

  @override
  List<Object?> get props => [car, cells];
}

/// Aracın tahtadan çıkma yolu.
enum ExitKind { gate, magicWand, colorBox }

/// İki renkli araç dış çerçevesini kapıda bıraktı (tahtada kalır).
final class ShellPeeled extends GameEvent {
  const ShellPeeled({
    required this.car,
    required this.shell,
    required this.gate,
  });

  final int car;
  final CarColor shell;
  final Gate gate;

  @override
  List<Object?> get props => [car, shell, gate];
}

/// Araç tahtadan çıktı.
final class CarExited extends GameEvent {
  const CarExited({
    required this.car,
    required this.color,
    required this.kind,
    this.gate,
  });

  final int car;
  final CarColor color;
  final ExitKind kind;

  /// Kapıdan çıktıysa kapı.
  final Gate? gate;

  @override
  List<Object?> get props => [car, color, kind, gate];
}

/// Yanlış renkteki kapı — araç geri döndü, hamle sayılmadı ("Yanlış kapı").
final class WrongGate extends GameEvent {
  const WrongGate(this.car, this.carColor, this.gate);

  final int car;
  final CarColor carColor;
  final Gate gate;

  @override
  List<Object?> get props => [car, carColor, gate];
}

/// Kilitli kapı — araç geri döndü, hamle sayılmadı ("Kapı kilitli").
final class GateLockedHit extends GameEvent {
  const GateLockedHit(this.car, this.gate, this.progress);

  final int car;
  final Gate gate;

  /// Koşulun ilerlemesi (çıkan araç; gereken `gate.lock!.count`).
  final int progress;

  @override
  List<Object?> get props => [car, gate, progress];
}

/// Kilit koşulu sağlandı, kapı açıldı ("Kapı açıldı"); bölüm boyunca açık.
final class GateOpened extends GameEvent {
  const GateOpened(this.gate);

  final Gate gate;

  @override
  List<Object?> get props => [gate];
}

/// Donmuş araç çözüldü, rengi göründü.
final class CarThawed extends GameEvent {
  const CarThawed(this.car, this.color);

  final int car;
  final CarColor color;

  @override
  List<Object?> get props => [car, color];
}

/// Kalan hamle eşiğe indi ("Son 3 hamle") — bölümde bir kez.
final class LowMoves extends GameEvent {
  const LowMoves(this.movesLeft);

  final int movesLeft;

  @override
  List<Object?> get props => [movesLeft];
}

/// Hamle bitti ve tahtada araç kaldı.
final class OutOfMoves extends GameEvent {
  const OutOfMoves(this.carsLeft);

  final int carsLeft;

  @override
  List<Object?> get props => [carsLeft];
}

/// Bütün araçlar çıktı — bölüm tamamlandı.
final class LevelCleared extends GameEvent {
  const LevelCleared(this.movesUsed);

  final int movesUsed;

  @override
  List<Object?> get props => [movesUsed];
}

/// Süreyi Dondur kullanıldı; sayaç [seconds] sn durur.
final class TimeFrozen extends GameEvent {
  const TimeFrozen(this.seconds);

  final double seconds;

  @override
  List<Object?> get props => [seconds];
}

/// Dondurma bitti, sayaç yeniden akıyor.
final class FreezeEnded extends GameEvent {
  const FreezeEnded();
}

/// Kalan süre eşiğe indi (bir kez) — uyarı sesi.
final class LowTime extends GameEvent {
  const LowTime(this.secondsLeft);

  final double secondsLeft;

  @override
  List<Object?> get props => [secondsLeft];
}

/// Süre bitti ve tahtada araç kaldı ("Süren bitti").
final class TimeUp extends GameEvent {
  const TimeUp(this.carsLeft);

  final int carsLeft;

  @override
  List<Object?> get props => [carsLeft];
}
