import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:traffic_tangle/data/repository/level_repository.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/presentation/section_select/bloc/section_select_event.dart';
import 'package:traffic_tangle/presentation/section_select/bloc/section_select_state.dart';

class SectionSelectBloc extends Bloc<SectionSelectEvent, SectionSelectState> {
  SectionSelectBloc(this._levels, this._progress)
    : super(const SectionSelectLoading()) {
    on<SectionSelectStarted>(_onStarted, transformer: restartable());
    on<SectionSelectWorldChanged>(_onWorldChanged);
    on<SectionSelectLevelTapped>(_onLevelTapped);
  }

  final LevelRepository _levels;
  final ProgressRepository _progress;

  Future<void> _onStarted(
    SectionSelectStarted event,
    Emitter<SectionSelectState> emit,
  ) async {
    try {
      final worlds = await _levels.listWorlds();
      await emit.forEach(
        _progress.watchProgress(),
        onData: (p) {
          final s = state;
          final initial = ((p.lastPlayedLevel - 1) ~/ GameConfig.levelsPerWorld)
              .clamp(
                0,
                worlds.length - 1,
              );
          return SectionSelectLoaded(
            worlds: worlds,
            completedLevels: p.completedLevels.toSet(),
            highestUnlockedLevel: p.highestUnlockedLevel,
            coins: p.coins,
            worldIndex: s is SectionSelectLoaded ? s.worldIndex : initial,
          );
        },
        onError: (_, _) => const SectionSelectError(),
      );
    } on Object {
      emit(const SectionSelectError());
    }
  }

  void _onWorldChanged(
    SectionSelectWorldChanged event,
    Emitter<SectionSelectState> emit,
  ) {
    final s = state;
    if (s is SectionSelectLoaded && s.worldIndex != event.worldIndex) {
      emit(s.copyWith(worldIndex: event.worldIndex));
    }
  }

  void _onLevelTapped(
    SectionSelectLevelTapped event,
    Emitter<SectionSelectState> emit,
  ) {
    final s = state;
    // Geçilmiş bölüme geri dönülmez.
    if (s is! SectionSelectLoaded || event.level < s.currentLevel) return;
    final kind = s.statusOf(event.level) == LevelTileStatus.locked
        ? SectionSelectNavKind.locked
        : SectionSelectNavKind.play;
    emit(s.copyWith(nav: SectionSelectNav(kind, event.level)));
    emit(s.copyWith());
  }
}
