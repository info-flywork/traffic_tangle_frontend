import 'package:traffic_tangle/core/game/game_feedback.dart';
import 'package:traffic_tangle/core/utils/app_clock.dart';
import 'package:traffic_tangle/data/model/progress/booster_type.dart';
import 'package:traffic_tangle/data/model/progress/level_result.dart';
import 'package:traffic_tangle/data/model/progress/saved_game.dart';
import 'package:traffic_tangle/data/repository/level_repository.dart';
import 'package:traffic_tangle/data/repository/progress_remote.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/game/game_notice.dart';
import 'package:traffic_tangle/domain/game/game_session.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';

/// Oyun BLoC'unun repository + oturum işleri
/// (BLoC yalnızca olay → çağrı → emit).
class GameActions {
  GameActions(this._levels, this._progress, this.feedback);

  final LevelRepository _levels;
  final ProgressRepository _progress;
  final GameFeedback feedback;

  /// Bölümün (bu oturumda) başladığı an — sunucu kırpması için süre.
  DateTime _startedAt = AppClock.now();

  /// await sonrası: ilerleme değişimlerinin (coin / stok) güncel hali.
  GameReady fresh(GameReady s) {
    final p = _progress.current;
    return s.copyWith(
      coins: p.coins,
      freezeCount: p.freezeTimeCount,
      wandCount: p.magicWandCount,
      colorBoxCount: p.colorBoxCount,
      hintCount: p.hintCount,
    );
  }

  /// Açılış: bölümü yükler, oturumu kurar (kayıttan devam ya da yeni).
  Future<GameReady> load(GameArgs? args) async {
    const devLevel = int.fromEnvironment('DEV_LEVEL');
    final saved = devLevel > 0 ? null : args?.savedGame;
    final number = devLevel > 0 && args?.mode != GameLaunchMode.tutorial
        ? devLevel
        : switch (args?.mode) {
            GameLaunchMode.tutorial => 1,
            GameLaunchMode.resume => saved!.levelNumber,
            _ => args?.levelNumber ?? _progress.current.highestUnlockedLevel,
          };
    // DEV_LEVEL: yalnız test derlemesinde (--dart-define) belirli bölümü açar.
    final base = await _levels.getLevel(number);
    final level = base.copyWith(timeLimitSeconds: base.timeLimitSeconds * 2);
    final resume = args?.mode == GameLaunchMode.resume && saved != null;
    final session = resume
        ? GameSession.fromJson(level, saved.board)
        : GameSession(level);
    _startedAt = AppClock.now();
    await _progress.setLastPlayedLevel(number);
    feedback.sound.startMusic();
    final p = _progress.current;
    return tutorial(
      GameReady(
        session: session,
        snapshot: session.snapshot,
        phase: resume ? GamePhase.resumeOffer : GamePhase.intro,
        mode: args?.mode ?? GameLaunchMode.play,
        coins: p.coins,
        freezeCount: p.freezeTimeCount,
        wandCount: p.magicWandCount,
        colorBoxCount: p.colorBoxCount,
        hintCount: p.hintCount,
        hintPrice: number <= GameConfig.freeHintUntilLevel
            ? 0
            : GameConfig.hintPrice,
        saved: resume ? saved : null,
      ),
    );
  }

  /// Öğretici adımı: yalnızca sıradaki araç sürüklenir,
  /// el işaretçisi onu gösterir.
  GameReady tutorial(GameReady s) {
    if (!s.isTutorial) return s;
    final car = tutorialCar(s.snapshot);
    s.session.restrictTo(car);
    final hint = s.session.findHint();
    return s.copyWith(
      tutorialStep: s.snapshot.carsExited + 1,
      tutorialHint: hint != null && hint.car == car ? hint : null,
    );
  }

  /// Yeni oturum (Sıfırla / Tekrar dene / Baştan başla); kayıt silinir.
  Future<GameReady> restart(GameReady s) async {
    await _progress.clearSavedGame();
    _startedAt = AppClock.now();
    final session = GameSession(s.level);
    return tutorial(
      s.copyWith(
        session: session,
        snapshot: session.snapshot,
        phase: GamePhase.intro,
        notice: null,
        saved: null,
        outOfMoves: false,
      ),
    );
  }

  /// İpucu: çözüm yok → hintNone; coin yok → hintNoCoin; yoksa vurgu + düşüm.
  Future<GameReady> hint(GameReady s) async {
    final hint = s.session.findHint();
    if (hint == null) {
      return s.copyWith(phase: GamePhase.hintNone, before: s.phase);
    }
    // Ücretsiz ipucu bölümlerinde stok harcanmaz; yoksa önce stoktan.
    final fromStock =
        s.hintPrice > 0 &&
        await _progress.useBooster(
          BoosterType.hint,
          levelNumber: s.level.number,
        );
    if (!fromStock &&
        !await _progress.spendCoins(
          s.hintPrice,
          SpendReason.hint,
          levelNumber: s.level.number,
        )) {
      return s.copyWith(
        phase: GamePhase.hintNoCoin,
        before: s.phase,
        cardPrice: s.hintPrice,
      );
    }
    feedback.onHint();
    s.session.showHint(hint);
    return s.copyWith(
      phase: GamePhase.playing,
      snapshot: s.session.snapshot,
      notice: GameNotice(
        GameNoticeKind.hint,
        hint: hint,
        coinsBefore: s.coins,
        price: fromStock ? 0 : s.hintPrice,
      ),
    );
  }

  /// Renk Kutusu: önce stoktan, yoksa coin; yetmezse false (düşüm yok).
  Future<bool> payColorBox(GameReady s) async =>
      await _progress.useBooster(
        BoosterType.colorBox,
        levelNumber: s.level.number,
      ) ||
      await _progress.spendCoins(
        GameConfig.colorBoxPrice,
        SpendReason.colorBox,
        levelNumber: s.level.number,
      );

  Future<bool> useWand(GameReady s) =>
      _progress.useBooster(BoosterType.magicWand, levelNumber: s.level.number);

  Future<GameReady> freeze(GameReady s) async {
    if (!await _progress.useBooster(
      BoosterType.freezeTime,
      levelNumber: s.level.number,
    )) {
      return s;
    }
    feedback.onEvents(s.session.freezeTime());
    return s.copyWith(snapshot: s.session.snapshot, phase: GamePhase.playing);
  }

  /// Altınla +30 saniye ya da (hamle sınırı bittiyse) +5 hamle.
  Future<GameReady> buyExtra(GameReady s) async {
    final moves = s.outOfMoves;
    final price = moves
        ? GameConfig.extraMovesPrice
        : GameConfig.extraTimePrice;
    if (!await _progress.spendCoins(
      price,
      moves ? SpendReason.extraMoves : SpendReason.extraTime,
      levelNumber: s.level.number,
    )) {
      return s.copyWith(
        phase: GamePhase.hintNoCoin,
        before: GamePhase.outOfTime,
        cardPrice: price,
      );
    }
    return grantExtra(s);
  }

  /// Ek süre / hamleyi verir, aynı tahtada oyunu sürdürür.
  GameReady grantExtra(GameReady s) {
    s.outOfMoves ? s.session.addMoves() : s.session.addTime();
    return s.copyWith(
      snapshot: s.session.snapshot,
      phase: GamePhase.playing,
      outOfMoves: false,
    );
  }

  Future<void> markTutorialSeen() => _progress.markTutorialSeen();

  /// Bölümden vazgeçildi: süre / hamle bitince ya da başlamış bölümden
  /// çıkınca / yeniden başlayınca bir can düşer. Henüz başlamamış (giriş
  /// ekranındaki) bölümde ve öğreticide can harcanmaz.
  Future<void> loseLifeIfFailed(GameReady s) async {
    if (s.isTutorial ||
        s.phase == GamePhase.cleared ||
        s.phase == GamePhase.resumeOffer) {
      return;
    }
    final started =
        s.phase == GamePhase.outOfTime ||
        s.phase == GamePhase.playing ||
        (s.isModal && s.before == GamePhase.playing);
    if (started) await _progress.loseLife();
  }

  bool get outOfLives => _progress.lives.isEmpty;

  /// Süre: saatin işlediği süre (kayıttan devamda öncesi dahil) ile bu
  /// oturumun duvar saatinden büyüğü — dondurma / duraklatma kırpmaya
  /// takılmasın (sunucu üst sınırı kendisi kırpar).
  Future<LevelResult> complete(GameReady s, int movesUsed) {
    final clock = s.session.clock;
    final clockMs = ((clock.total - clock.remaining) * 1000).round();
    final wallMs = AppClock.now().difference(_startedAt).inMilliseconds;
    return _progress.completeLevel(
      s.level.number,
      movesUsed: movesUsed,
      goldTiles: s.session.collectedGold.length,
      durationMs: clockMs > wallMs ? clockMs : wallMs,
    );
  }

  /// Yarım bölümü kaydeder (öğretici / süre bitti / bitmiş bölümde kaydedilmez).
  Future<void> save(GameReady s) async {
    final snap = s.snapshot;
    if (s.isTutorial || s.phase == GamePhase.outOfTime || !snap.isPlaying) {
      return;
    }
    await _progress.saveGame(
      SavedGame(
        levelNumber: snap.levelNumber,
        movesUsed: snap.movesUsed,
        carsExited: snap.carsExited,
        board: s.session.toJson(),
        savedAt: AppClock.now(),
      ),
    );
  }
}
