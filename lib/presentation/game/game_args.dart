import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/data/model/progress/saved_game.dart';

enum GameLaunchMode { tutorial, play, resume }

/// Oyun ekranına `extra:` ile geçirilen açılış bilgisi.
class GameArgs extends Equatable {
  const GameArgs._(this.mode, {this.levelNumber, this.savedGame});

  /// İlk kullanıcı: öğretici bölüm.
  const GameArgs.tutorial() : this._(GameLaunchMode.tutorial);

  /// Belirli bölümü oyna.
  const GameArgs.play(int levelNumber)
    : this._(GameLaunchMode.play, levelNumber: levelNumber);

  /// Kayıtlı yarım bölüme dön.
  const GameArgs.resume(SavedGame savedGame)
    : this._(GameLaunchMode.resume, savedGame: savedGame);

  final GameLaunchMode mode;
  final int? levelNumber;
  final SavedGame? savedGame;

  @override
  List<Object?> get props => [mode, levelNumber, savedGame];
}
