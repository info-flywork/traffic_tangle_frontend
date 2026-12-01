import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/domain/game/game_events.dart';
import 'package:traffic_tangle/domain/game/game_snapshot.dart';
import 'package:traffic_tangle/domain/game/level.dart';

enum GameNoticeKind { wrongGate, gateLocked, gateOpened, lowMoves, hint }

/// Bilgi / uyarı bandının içeriği (saf veri; metin view'da LocaleKeys ile).
class GameNotice extends Equatable {
  const GameNotice(
    this.kind, {
    this.color,
    this.gate,
    this.hint,
    this.coinsBefore = 0,
    this.price = 0,
  });

  final GameNoticeKind kind;
  final CarColor? color;
  final Gate? gate;
  final GameHint? hint;
  final int coinsBefore;
  final int price;

  /// Süreli bantlar 2 sn sonra kapanır; ipucu bir sonraki hamleye kadar kalır.
  bool get autoDismiss => kind != GameNoticeKind.hint;

  /// Hamle olaylarından bant; yoksa null.
  static GameNotice? fromEvents(List<GameEvent> events) {
    GameNotice? notice;
    for (final e in events) {
      switch (e) {
        case WrongGate(:final carColor, :final gate):
          notice = GameNotice(
            GameNoticeKind.wrongGate,
            color: carColor,
            gate: gate,
          );
        case GateLockedHit(:final gate):
          notice = GameNotice(GameNoticeKind.gateLocked, gate: gate);
        case GateOpened(:final gate):
          notice = GameNotice(GameNoticeKind.gateOpened, gate: gate);
        case LowMoves():
          notice ??= const GameNotice(GameNoticeKind.lowMoves);
        default:
      }
    }
    return notice;
  }

  @override
  List<Object?> get props => [kind, color, gate, hint, coinsBefore, price];
}

/// Öğretici adımı: en küçük kimlikli kalan araç (kırmızı → mavi → sarı).
int? tutorialCar(GameSnapshot snapshot) {
  if (snapshot.cars.isEmpty) return null;
  return snapshot.cars.map((c) => c.id).reduce((a, b) => a < b ? a : b);
}
