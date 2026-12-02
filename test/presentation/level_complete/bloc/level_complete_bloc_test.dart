import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:traffic_tangle/data/model/progress/level_result.dart';
import 'package:traffic_tangle/data/model/progress/result_kind.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/presentation/level_complete/bloc/level_complete_bloc.dart';
import 'package:traffic_tangle/presentation/level_complete/bloc/level_complete_event.dart';
import 'package:traffic_tangle/presentation/level_complete/bloc/level_complete_state.dart';

class _MockProgress extends Mock implements ProgressRepository {}

void main() {
  late _MockProgress progress;
  const level = LevelResult(
    levelNumber: 9,
    movesUsed: 9,
    coinsEarned: 50,
    coinBalance: 450,
  );
  const finale = LevelResult(
    levelNumber: 200,
    movesUsed: 20,
    coinsEarned: 50,
    coinBalance: 1450,
    kind: ResultKind.finale,
    finaleBonus: 1000,
  );

  setUp(() {
    progress = _MockProgress();
    when(() => progress.markFinaleShown()).thenAnswer((_) async {});
  });

  blocTest<LevelCompleteBloc, LevelCompleteState>(
    'başlangıç: sayaç eski değerden başlar, finalde bir kez işaretlenir',
    build: () => LevelCompleteBloc(progress),
    act: (b) => b.add(const LevelCompleteStarted(finale)),
    expect: () => [
      const LevelCompleteAnimating(result: finale, previousBalance: 400),
    ],
    verify: (_) => verify(() => progress.markFinaleShown()).called(1),
  );

  blocTest<LevelCompleteBloc, LevelCompleteState>(
    'bölümde final işareti yok; animasyon bitince Ready, sonra çıkış',
    build: () => LevelCompleteBloc(progress),
    act: (b) => b
      ..add(const LevelCompleteStarted(level))
      ..add(const LevelCompleteNextRequested())
      ..add(const LevelCompleteAnimationFinished())
      ..add(const LevelCompleteNextRequested()),
    expect: () => [
      const LevelCompleteAnimating(result: level, previousBalance: 400),
      const LevelCompleteReady(result: level, previousBalance: 400),
      const LevelCompleteReady(
        result: level,
        previousBalance: 400,
        exit: LevelCompleteExit.nextLevel,
      ),
    ],
    verify: (_) => verifyNever(() => progress.markFinaleShown()),
  );
}
