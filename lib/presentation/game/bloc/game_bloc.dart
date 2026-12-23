import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:traffic_tangle/core/game/game_feedback.dart';
import 'package:traffic_tangle/data/repository/level_repository.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/game/game_events.dart' as engine;
import 'package:traffic_tangle/domain/game/game_notice.dart';
import 'package:traffic_tangle/domain/game/game_session.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_event.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/game_actions.dart';

/// Oyun ekranı aşama makinesi (kurallar GameSession'da,
/// repository işleri GameActions'ta).
class GameBloc extends Bloc<GameEvent, GameState> {
  GameBloc(LevelRepository levels, this._progress, this.feedback)
    : _actions = GameActions(levels, _progress, feedback),
      super(const GameLoading()) {
    on<GameStarted>(_onStarted);
    on<GameProgressChanged>(_onProgress);
    on<GameIntroDismissed>(_onIntroDismissed);
    on<GameCarDropped>(_onDropped, transformer: sequential());
    on<GameSnakeStepped>(_onSnakeStep, transformer: sequential());
    on<GameNoticeDismissed>(_onNoticeDismissed);
    on<GameClockEvents>(_onClock);
    on<GamePauseTapped>((e, emit) => _modal(emit, GamePhase.paused));
    on<GameCarBumped>((e, emit) => feedback.onBump());
    on<GameResetTapped>((e, emit) => _modal(emit, GamePhase.resetConfirm));
    on<GameCardClosed>(_onCardClosed);
    on<GameRestarted>(_onRestarted, transformer: droppable());
    on<GameHintTapped>(_onHint, transformer: droppable());
    on<GameColorBoxTapped>(_onColorBox);
    on<GameColorPicked>(_onColorPicked, transformer: droppable());
    on<GameFreezeTapped>(_onFreeze, transformer: droppable());
    on<GameMagicWandTapped>(_onWand);
    on<GameCarWanded>(_onCarWanded, transformer: droppable());
    on<GameExtraBought>(_onExtra, transformer: droppable());
    on<GameExtraEarned>(_onExtraEarned);
    on<GameResumeSavedTapped>(
      (e, emit) =>
          _set(emit, (s) => s.copyWith(phase: GamePhase.playing, saved: null)),
    );
    on<GameTutorialSkipped>(_onTutorialSkipped);
    on<GameAppBackgrounded>(_onBackgrounded);
    on<GameCityTapped>(_onCity, transformer: droppable());
    on<GameBackTapped>(_onBack, transformer: droppable());
  }

  final ProgressRepository _progress;
  final GameActions _actions;
  final GameFeedback feedback;
  StreamSubscription<dynamic>? _progressSub;

  GameReady? get _ready => state is GameReady ? state as GameReady : null;

  void _set(Emitter<GameState> emit, GameReady Function(GameReady s) f) {
    final s = _ready;
    if (s != null) emit(f(s));
  }

  bool _active(GameReady s) =>
      s.phase == GamePhase.intro || s.phase == GamePhase.playing;

  Future<void> _onStarted(GameStarted event, Emitter<GameState> emit) async {
    emit(const GameLoading());
    try {
      emit(await _actions.load(event.args));
      await _progressSub?.cancel();
      _progressSub = _progress.watchProgress().listen(
        (p) => add(GameProgressChanged(p)),
      );
    } on Object {
      emit(const GameError());
    }
  }

  void _onIntroDismissed(GameIntroDismissed e, Emitter<GameState> emit) => _set(
    emit,
    (s) =>
        s.phase == GamePhase.intro ? s.copyWith(phase: GamePhase.playing) : s,
  );

  void _onProgress(GameProgressChanged e, Emitter<GameState> emit) {
    final s = _ready;
    if (s == null) return;
    final p = e.progress;
    emit(
      s.copyWith(
        coins: p.coins,
        freezeCount: p.freezeTimeCount,
        wandCount: p.magicWandCount,
        colorBoxCount: p.colorBoxCount,
        hintCount: p.hintCount,
      ),
    );
  }

  Future<void> _onDropped(GameCarDropped e, Emitter<GameState> emit) async {
    final s = _ready;
    if (s == null || !_active(s) || e.cells == 0) return;
    await _play(s, () => s.session.play(SlideMove(e.car, e.cells)), emit);
  }

  Future<void> _onSnakeStep(GameSnakeStepped e, Emitter<GameState> emit) async {
    final s = _ready;
    if (s == null || !_active(s)) return;
    await _play(
      s,
      () =>
          s.session.playSnakeStep(e.car, (e.row, e.col), fromTail: e.fromTail),
      emit,
    );
  }

  /// Motor çağrısı: ses / titreşim → olaylar → state (bölüm bitişi dahil).
  Future<void> _play(
    GameReady s,
    MoveOutcome Function() action,
    Emitter<GameState> emit,
  ) async {
    final before = s.session.collectedGold.length;
    final events = action().events;
    if (s.session.collectedGold.length > before) feedback.onCoins();
    feedback.onEvents(events);
    final moved = events.any(
      (e) =>
          e is engine.CarMoved ||
          e is engine.CarExited ||
          e is engine.ShellPeeled,
    );
    final notice = GameNotice.fromEvents(events) ?? (moved ? null : s.notice);
    var next = _actions.fresh(
      s.copyWith(
        phase: GamePhase.playing,
        snapshot: s.session.snapshot,
        notice: notice,
      ),
    );
    if (events.any((e) => e is engine.OutOfMoves)) {
      next = next.copyWith(phase: GamePhase.outOfTime, outOfMoves: true);
    }
    final cleared = events.whereType<engine.LevelCleared>().firstOrNull;
    if (cleared == null) return emit(_actions.tutorial(next));
    next = next.copyWith(phase: GamePhase.cleared, notice: null);
    emit(next);
    if (s.isTutorial) {
      await _actions.markTutorialSeen();
      return emit(next.copyWith(exit: GameExit.city));
    }
    final result = await _actions.complete(s, cleared.movesUsed);
    emit(next.copyWith(exit: GameExit.levelComplete, result: result));
  }

  void _onNoticeDismissed(GameNoticeDismissed e, Emitter<GameState> emit) {
    final s = _ready;
    if (s != null && s.notice == e.notice) emit(s.copyWith(notice: null));
  }

  void _onClock(GameClockEvents e, Emitter<GameState> emit) {
    final s = _ready;
    if (s == null) return;
    feedback.onEvents(e.events);
    final up = e.events.any((x) => x is engine.TimeUp);
    emit(
      s.copyWith(
        snapshot: s.session.snapshot,
        phase: up ? GamePhase.outOfTime : null,
        outOfMoves: up ? false : null,
      ),
    );
  }

  /// Modal kart açılır; kapanınca [GameReady.before] aşamasına dönülür.
  void _modal(Emitter<GameState> emit, GamePhase phase) {
    final s = _ready;
    if (s == null || s.phase == GamePhase.outOfTime) return;
    if (s.phase == GamePhase.cleared) return;
    final before = s.isModal
        ? s.before
        : (s.phase == GamePhase.intro ? GamePhase.intro : GamePhase.playing);
    emit(s.copyWith(phase: phase, before: before));
  }

  void _onCardClosed(GameCardClosed e, Emitter<GameState> emit) {
    final s = _ready;
    if (s == null) return;
    final picking =
        s.phase == GamePhase.colorPicking || s.phase == GamePhase.wandPicking;
    emit(s.copyWith(phase: picking ? GamePhase.playing : s.before));
  }

  Future<void> _onRestarted(GameRestarted e, Emitter<GameState> emit) async {
    final s = _ready;
    if (s == null) return;
    await _actions.loseLifeIfFailed(s);
    if (!s.isTutorial && _actions.outOfLives) {
      return emit(s.copyWith(exit: GameExit.sectionSelect));
    }
    emit(await _actions.restart(s));
  }

  Future<void> _onHint(GameHintTapped e, Emitter<GameState> emit) async {
    final s = _ready;
    if (s != null && _active(s)) emit(_actions.fresh(await _actions.hint(s)));
  }

  void _onColorBox(GameColorBoxTapped e, Emitter<GameState> emit) {
    final s = _ready;
    if (s == null) return;
    if (s.phase == GamePhase.colorPicking) {
      emit(s.copyWith(phase: GamePhase.playing));
    } else if (_active(s)) {
      emit(s.copyWith(phase: GamePhase.colorPicking, notice: null));
    }
  }

  Future<void> _onColorPicked(
    GameColorPicked e,
    Emitter<GameState> emit,
  ) async {
    final s = _ready;
    if (s == null || s.phase != GamePhase.colorPicking) return;
    final playing = s.copyWith(phase: GamePhase.playing);
    if (s.session.colorBoxTargets(e.color).isEmpty) return emit(playing);
    if (!await _actions.payColorBox(s)) {
      return emit(
        _actions.fresh(
          s.copyWith(
            phase: GamePhase.hintNoCoin,
            before: GamePhase.playing,
            cardPrice: GameConfig.colorBoxPrice,
          ),
        ),
      );
    }
    await _play(playing, () => s.session.useColorBox(e.color), emit);
  }

  Future<void> _onFreeze(GameFreezeTapped e, Emitter<GameState> emit) async {
    final s = _ready;
    if (s != null && _active(s)) emit(_actions.fresh(await _actions.freeze(s)));
  }

  void _onWand(GameMagicWandTapped e, Emitter<GameState> emit) {
    final s = _ready;
    if (s == null) return;
    if (s.phase == GamePhase.wandPicking) {
      emit(s.copyWith(phase: GamePhase.playing));
    } else if (_active(s) && s.wandCount > 0) {
      emit(s.copyWith(phase: GamePhase.wandPicking, notice: null));
    }
  }

  Future<void> _onCarWanded(GameCarWanded e, Emitter<GameState> emit) async {
    final s = _ready;
    if (s == null || s.phase != GamePhase.wandPicking) return;
    if (!await _actions.useWand(s)) return;
    await _play(
      s.copyWith(phase: GamePhase.playing),
      () => s.session.useMagicWand(e.car),
      emit,
    );
  }

  Future<void> _onExtra(GameExtraBought e, Emitter<GameState> emit) async {
    final s = _ready;
    if (s != null && s.phase == GamePhase.outOfTime) {
      emit(_actions.fresh(await _actions.buyExtra(s)));
    }
  }

  /// Reklamla devam: her denemede bir kez.
  void _onExtraEarned(GameExtraEarned e, Emitter<GameState> emit) {
    final s = _ready;
    if (s == null || s.phase != GamePhase.outOfTime) return;
    if (s.session.adContinueUsed) return;
    s.session.markAdContinueUsed();
    emit(_actions.grantExtra(s));
  }

  Future<void> _onTutorialSkipped(
    GameTutorialSkipped e,
    Emitter<GameState> emit,
  ) async {
    final s = _ready;
    if (s == null) return;
    await _actions.markTutorialSeen();
    // Atlanan öğretici bölümü geçilmiş sayılır: sıradaki bölüm açılır, aynı
    // öğretici tahtası tekrar gelmez.
    try {
      await _progress.completeLevel(
        s.level.number,
        movesUsed: s.level.cars.length,
        durationMs: 20000,
      );
    } on Object catch (_) {}
    emit(s.copyWith(exit: GameExit.city));
  }

  Future<void> _onBackgrounded(
    GameAppBackgrounded e,
    Emitter<GameState> emit,
  ) async {
    final s = _ready;
    if (s == null) return;
    if (!_active(s) && s.phase != GamePhase.colorPicking) return;
    await _actions.save(s);
    final intro = s.phase == GamePhase.intro;
    emit(
      s.copyWith(
        phase: GamePhase.paused,
        before: intro ? GamePhase.intro : GamePhase.playing,
      ),
    );
  }

  Future<void> _onCity(GameCityTapped e, Emitter<GameState> emit) async {
    final s = _ready;
    if (s == null) return;
    await _actions.loseLifeIfFailed(s);
    await _actions.save(s);
    emit(s.copyWith(exit: GameExit.city));
  }

  void _onBack(GameBackTapped e, Emitter<GameState> emit) {
    final s = _ready;
    if (s == null) return;
    if (s.phase == GamePhase.intro) {
      emit(s.copyWith(exit: GameExit.sectionSelect));
    } else if (_active(s)) {
      emit(s.copyWith(phase: GamePhase.paused, before: GamePhase.playing));
    } else if (s.phase != GamePhase.outOfTime && s.phase != GamePhase.cleared) {
      if (!isClosed) add(const GameCardClosed());
    }
  }

  @override
  Future<void> close() {
    unawaited(_progressSub?.cancel());
    return super.close();
  }
}
