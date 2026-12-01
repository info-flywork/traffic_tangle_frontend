import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/data/model/progress/level_result.dart';

sealed class LevelCompleteEvent extends Equatable {
  const LevelCompleteEvent();

  @override
  List<Object?> get props => [];
}

/// Bölüm sonucu (`extra`) ile ekran açıldı;
/// ödül sayacı eski → yeni değere sayar.
final class LevelCompleteStarted extends LevelCompleteEvent {
  const LevelCompleteStarted(this.result);

  final LevelResult result;

  @override
  List<Object?> get props => [result];
}

/// Ödül animasyonu bitti → butonlar aktif.
final class LevelCompleteAnimationFinished extends LevelCompleteEvent {
  const LevelCompleteAnimationFinished();
}

/// "Sonraki bölüm" / "Sonraki dünya".
final class LevelCompleteNextRequested extends LevelCompleteEvent {
  const LevelCompleteNextRequested();
}

/// Final: "Bölümleri tekrar oyna".
final class LevelCompleteReplayRequested extends LevelCompleteEvent {
  const LevelCompleteReplayRequested();
}
