import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/data/model/progress/level_result.dart';

enum LevelCompleteExit { nextLevel, replayLevels }

sealed class LevelCompleteState extends Equatable {
  const LevelCompleteState();

  @override
  List<Object?> get props => [];
}

final class LevelCompleteInitial extends LevelCompleteState {
  const LevelCompleteInitial();
}

/// Ödül sayacı çalışıyor; butonlar pasif.
final class LevelCompleteAnimating extends LevelCompleteState {
  const LevelCompleteAnimating({
    required this.result,
    required this.previousBalance,
  });

  final LevelResult result;
  final int previousBalance;

  @override
  List<Object?> get props => [result, previousBalance];
}

final class LevelCompleteReady extends LevelCompleteState {
  const LevelCompleteReady({
    required this.result,
    required this.previousBalance,
    this.exit,
  });

  final LevelResult result;
  final int previousBalance;
  final LevelCompleteExit? exit;

  @override
  List<Object?> get props => [result, previousBalance, exit];
}
