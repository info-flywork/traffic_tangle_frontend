import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';
import 'package:traffic_tangle/domain/game/game_events.dart' as engine;
import 'package:traffic_tangle/domain/game/level.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';

sealed class GameEvent extends Equatable {
  const GameEvent();

  @override
  List<Object?> get props => [];
}

/// Ekran açıldı; [args] null → en yüksek açık bölüm.
final class GameStarted extends GameEvent {
  const GameStarted([this.args]);

  final GameArgs? args;

  @override
  List<Object?> get props => [args];
}

final class GameProgressChanged extends GameEvent {
  const GameProgressChanged(this.progress);

  final PlayerProgress progress;

  @override
  List<Object?> get props => [progress];
}

/// İntro bandı: ilk dokunuş (süre başlar).
final class GameIntroDismissed extends GameEvent {
  const GameIntroDismissed();
}

/// Araç sürüklenip bırakıldı; [cells] işaretli (+ sağ / aşağı).
final class GameCarDropped extends GameEvent {
  const GameCarDropped(this.car, this.cells);

  final int car;
  final int cells;

  @override
  List<Object?> get props => [car, cells];
}

/// Yılan otobüsün ucu ([fromTail]) komşu hücreye ([row], [col]) sürüklendi
/// (tahta dışı = kapıdan çıkış denemesi).
final class GameSnakeStepped extends GameEvent {
  const GameSnakeStepped(
    this.car,
    this.row,
    this.col, {
    required this.fromTail,
  });

  final int car;
  final int row;
  final int col;
  final bool fromTail;

  @override
  List<Object?> get props => [car, row, col, fromTail];
}

final class GameNoticeDismissed extends GameEvent {
  const GameNoticeDismissed(this.notice);

  final Object notice;

  @override
  List<Object?> get props => [notice];
}

/// Süre kontrolcüsünden gelen motor olayları (TimeUp, LowTime …).
final class GameClockEvents extends GameEvent {
  const GameClockEvents(this.events);

  final List<engine.GameEvent> events;

  @override
  List<Object?> get props => [events];
}

final class GamePauseTapped extends GameEvent {
  const GamePauseTapped();
}

/// Modal kart kapandı (Devam et / Oynamaya devam et / Vazgeç).
final class GameCardClosed extends GameEvent {
  const GameCardClosed();
}

final class GameResetTapped extends GameEvent {
  const GameResetTapped();
}

/// Sıfırla / Tekrar dene / Yeniden başlat / Baştan başla.
final class GameRestarted extends GameEvent {
  const GameRestarted();
}

final class GameHintTapped extends GameEvent {
  const GameHintTapped();
}

final class GameColorBoxTapped extends GameEvent {
  const GameColorBoxTapped();
}

final class GameColorPicked extends GameEvent {
  const GameColorPicked(this.color);

  final CarColor color;

  @override
  List<Object?> get props => [color];
}

final class GameFreezeTapped extends GameEvent {
  const GameFreezeTapped();
}

final class GameMagicWandTapped extends GameEvent {
  const GameMagicWandTapped();
}

final class GameCarWanded extends GameEvent {
  const GameCarWanded(this.car);

  final int car;

  @override
  List<Object?> get props => [car];
}

/// +15 saniye (ya da hamle varyantında +5 hamle) satın al.
final class GameExtraBought extends GameEvent {
  const GameExtraBought();
}

/// Reklam sonuna kadar izlendi: aynı ek süre / hamle, altın düşmeden.
final class GameExtraEarned extends GameEvent {
  const GameExtraEarned();
}

final class GameResumeSavedTapped extends GameEvent {
  const GameResumeSavedTapped();
}

final class GameTutorialSkipped extends GameEvent {
  const GameTutorialSkipped();
}

final class GameAppBackgrounded extends GameEvent {
  const GameAppBackgrounded();
}

/// Şehre dön (yarım bölüm kaydedilir).
final class GameCityTapped extends GameEvent {
  const GameCityTapped();
}

final class GameBackTapped extends GameEvent {
  const GameBackTapped();
}

/// Dokunulan araç önündeki araca çarpıp geri sekti (yalnız ses + titreşim).
final class GameCarBumped extends GameEvent {
  const GameCarBumped();
}
