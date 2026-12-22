import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:traffic_tangle/core/sound/sound_manager.dart';
import 'package:traffic_tangle/data/model/progress/result_kind.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/presentation/level_complete/bloc/level_complete_event.dart';
import 'package:traffic_tangle/presentation/level_complete/bloc/level_complete_state.dart';

/// Ödül repository'de `completeLevel` ile zaten kaydedildi; burada yalnızca
/// sayaç animasyonu → butonların açılması ve çıkış yönü yönetilir.
class LevelCompleteBloc extends Bloc<LevelCompleteEvent, LevelCompleteState> {
  LevelCompleteBloc(this._progress, {this.sound})
    : super(const LevelCompleteInitial()) {
    on<LevelCompleteStarted>(_onStarted);
    on<LevelCompleteAnimationFinished>(_onAnimationFinished);
    on<LevelCompleteNextRequested>(_onNextTapped);
    on<LevelCompleteReplayRequested>(_onReplayTapped);
  }

  final SoundManager? sound;
  void coinArrived(bool last) => sound?.play(
    last ? GameSound.goldFinish : GameSound.goldTick,
    volume: last ? 0.72 : 0.54,
  );
  final ProgressRepository _progress;

  Future<void> _onStarted(
    LevelCompleteStarted event,
    Emitter<LevelCompleteState> emit,
  ) async {
    final r = event.result;
    final earned = r.coinsEarned + r.worldBonus + r.finaleBonus;
    emit(
      LevelCompleteAnimating(
        result: r,
        previousBalance: r.coinBalance - earned,
      ),
    );
    if (r.kind == ResultKind.finale) await _progress.markFinaleShown();
  }

  void _onAnimationFinished(
    LevelCompleteAnimationFinished event,
    Emitter<LevelCompleteState> emit,
  ) {
    final s = state;
    if (s is LevelCompleteAnimating) {
      emit(
        LevelCompleteReady(
          result: s.result,
          previousBalance: s.previousBalance,
        ),
      );
    }
  }

  void _onNextTapped(
    LevelCompleteNextRequested event,
    Emitter<LevelCompleteState> emit,
  ) => _exit(emit, LevelCompleteExit.nextLevel);

  void _onReplayTapped(
    LevelCompleteReplayRequested event,
    Emitter<LevelCompleteState> emit,
  ) => _exit(emit, LevelCompleteExit.replayLevels);

  void _exit(Emitter<LevelCompleteState> emit, LevelCompleteExit exit) {
    final s = state;
    if (s is LevelCompleteReady) {
      emit(
        LevelCompleteReady(
          result: s.result,
          previousBalance: s.previousBalance,
          exit: exit,
        ),
      );
    }
  }
}
