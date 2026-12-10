import 'package:traffic_tangle/core/haptics/haptic_manager.dart';
import 'package:traffic_tangle/core/sound/sound_manager.dart';
import 'package:traffic_tangle/domain/game/game_events.dart';

/// Motor olaylarını ses + titreşime çevirir. Oyun BLoC'u her hamlenin /
/// saatin olaylarını buraya verir (view'da getIt yok — AR-08).
class GameFeedback {
  GameFeedback(this.sound, this.haptics);

  static DateTime _lastSlide = DateTime(2000);

  final SoundManager sound;
  final HapticManager haptics;

  void onEvents(List<GameEvent> events) {
    for (final event in events) {
      switch (event) {
        case CarMoved():
          // Kayma sesi yok; yalnız hafif titreşim (her karede değil).
          final now = DateTime.now();
          if (now.difference(_lastSlide) > const Duration(milliseconds: 220)) {
            _lastSlide = now;
            haptics.light();
          }
        case CarExited(:final kind):
          sound.play(switch (kind) {
            ExitKind.gate => GameSound.carExit,
            ExitKind.magicWand => GameSound.wand,
            ExitKind.colorBox => GameSound.colorBox,
          });
          haptics.medium();
        case ShellPeeled():
          sound.play(GameSound.gateOpen);
          haptics.medium();
        case WrongGate():
        case GateLockedHit():
          sound.play(GameSound.wrongGate);
          haptics.heavy();
        case GateOpened():
          sound.play(GameSound.gateOpen);
          haptics.medium();
        case CarThawed():
          sound.play(GameSound.freeze, volume: 0.5);
        case TimeFrozen():
          sound.play(GameSound.freeze);
          haptics.light();
        case LowMoves():
        case LowTime():
          sound.play(GameSound.lowTime);
          haptics.light();
        case LevelCleared():
          sound.play(GameSound.levelComplete);
          haptics.medium();
        case OutOfMoves():
        case TimeUp():
          sound.play(GameSound.fail);
          haptics.heavy();
        case MoveRejected():
        case FreezeEnded():
          break;
      }
    }
  }

  /// İpucu gösterildi.
  void onHint() => sound.play(GameSound.hint);

  /// Coin harcandı / kazanıldı.
  void onCoins() {
    sound.play(GameSound.coin);
    haptics.light();
  }

  /// Buton dokunuşu.
  /// Dokunulan araç öndeki araca çarptı.
  void onBump() {
    sound.play(GameSound.carBump);
    haptics.medium();
  }

  void onTap() => sound.play(GameSound.tap, volume: 0.5);
}
