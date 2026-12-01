import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/data/model/progress/level_result.dart';
import 'package:traffic_tangle/data/model/progress/saved_game.dart';
import 'package:traffic_tangle/domain/game/game_notice.dart';
import 'package:traffic_tangle/domain/game/game_session.dart';
import 'package:traffic_tangle/domain/game/game_snapshot.dart';
import 'package:traffic_tangle/domain/game/level.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';

enum GamePhase {
  intro,
  playing,
  paused,
  resetConfirm,
  hintNoCoin,
  hintNone,
  colorPicking,
  wandPicking,
  resumeOffer,
  outOfTime,
  cleared,
}

/// Ekrandan çıkış (listener yönlendirir).
enum GameExit { city, levelComplete, sectionSelect }

sealed class GameState extends Equatable {
  const GameState();

  @override
  List<Object?> get props => [];
}

final class GameLoading extends GameState {
  const GameLoading();
}

const Object _keep = Object();

final class GameReady extends GameState {
  const GameReady({
    required this.session,
    required this.snapshot,
    this.phase = GamePhase.intro,
    this.before = GamePhase.playing,
    this.mode = GameLaunchMode.play,
    this.notice,
    this.coins = 0,
    this.freezeCount = 0,
    this.wandCount = 0,
    this.colorBoxCount = 0,
    this.hintCount = 0,
    this.hintPrice = 0,
    this.cardPrice = 0,
    this.tutorialStep = 0,
    this.tutorialHint,
    this.saved,
    this.outOfMoves = false,
    this.exit,
    this.result,
  });

  /// Motor oturumu (mutable referans; çizim [snapshot]'tan, süre kontrolcüden).
  final GameSession session;
  final GameSnapshot snapshot;
  final GamePhase phase;

  /// Modal kart kapanınca dönülecek aşama.
  final GamePhase before;
  final GameLaunchMode mode;
  final GameNotice? notice;
  final int coins;
  final int freezeCount;
  final int wandCount;

  /// Mağazadan alınan Renk Kutusu / İpucu stoğu; varsa önce stok harcanır.
  final int colorBoxCount;
  final int hintCount;

  /// İpucu fiyatı (B01–B03 ücretsiz → 0).
  final int hintPrice;

  /// Yetersiz-coin kartındaki fiyat.
  final int cardPrice;
  final int tutorialStep;
  final GameHint? tutorialHint;
  final SavedGame? saved;

  /// Hamle sınırı bitti (süre değil) → outOfTime kartının hamle varyantı.
  final bool outOfMoves;
  final GameExit? exit;
  final LevelResult? result;

  LevelDefinition get level => session.level;
  bool get isTutorial => mode == GameLaunchMode.tutorial;
  bool get isModal => switch (phase) {
    GamePhase.paused ||
    GamePhase.resetConfirm ||
    GamePhase.hintNoCoin ||
    GamePhase.hintNone ||
    GamePhase.resumeOffer ||
    GamePhase.outOfTime => true,
    _ => false,
  };

  GameReady copyWith({
    GameSession? session,
    GameSnapshot? snapshot,
    GamePhase? phase,
    GamePhase? before,
    Object? notice = _keep,
    int? coins,
    int? freezeCount,
    int? wandCount,
    int? colorBoxCount,
    int? hintCount,
    int? cardPrice,
    int? tutorialStep,
    Object? tutorialHint = _keep,
    Object? saved = _keep,
    bool? outOfMoves,
    Object? exit = _keep,
    Object? result = _keep,
  }) {
    return GameReady(
      session: session ?? this.session,
      snapshot: snapshot ?? this.snapshot,
      phase: phase ?? this.phase,
      before: before ?? this.before,
      mode: mode,
      notice: identical(notice, _keep) ? this.notice : notice as GameNotice?,
      coins: coins ?? this.coins,
      freezeCount: freezeCount ?? this.freezeCount,
      wandCount: wandCount ?? this.wandCount,
      colorBoxCount: colorBoxCount ?? this.colorBoxCount,
      hintCount: hintCount ?? this.hintCount,
      hintPrice: hintPrice,
      cardPrice: cardPrice ?? this.cardPrice,
      tutorialStep: tutorialStep ?? this.tutorialStep,
      tutorialHint: identical(tutorialHint, _keep)
          ? this.tutorialHint
          : tutorialHint as GameHint?,
      saved: identical(saved, _keep) ? this.saved : saved as SavedGame?,
      outOfMoves: outOfMoves ?? this.outOfMoves,
      exit: identical(exit, _keep) ? this.exit : exit as GameExit?,
      result: identical(result, _keep) ? this.result : result as LevelResult?,
    );
  }

  @override
  List<Object?> get props => [
    snapshot,
    phase,
    before,
    mode,
    notice,
    coins,
    freezeCount,
    wandCount,
    colorBoxCount,
    hintCount,
    hintPrice,
    cardPrice,
    tutorialStep,
    tutorialHint,
    saved,
    outOfMoves,
    exit,
    result,
    identityHashCode(session),
  ];
}

final class GameError extends GameState {
  const GameError();
}
