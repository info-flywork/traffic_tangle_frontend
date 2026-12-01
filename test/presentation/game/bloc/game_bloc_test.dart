import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:traffic_tangle/core/game/game_feedback.dart';
import 'package:traffic_tangle/core/sound/sound_manager.dart';
import 'package:traffic_tangle/data/model/progress/booster_type.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';
import 'package:traffic_tangle/data/repository/level_repository.dart';
import 'package:traffic_tangle/data/repository/progress_remote.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/domain/game/level_generator.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_bloc.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_event.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';

class _MockLevels extends Mock implements LevelRepository {}

class _MockProgress extends Mock implements ProgressRepository {}

class _MockFeedback extends Mock implements GameFeedback {}

class _MockSound extends Mock implements SoundManager {}

void main() {
  late _MockLevels levels;
  late _MockProgress progress;
  late _MockFeedback feedback;

  setUpAll(() {
    registerFallbackValue(SpendReason.hint);
    registerFallbackValue(BoosterType.hint);
  });

  setUp(() {
    levels = _MockLevels();
    progress = _MockProgress();
    feedback = _MockFeedback();
    final sound = _MockSound();
    when(() => feedback.sound).thenReturn(sound);
    when(sound.startMusic).thenReturn(null);
    when(() => progress.current).thenReturn(const PlayerProgress(coins: 350));
    when(
      () => progress.watchProgress(),
    ).thenAnswer((_) => const Stream.empty());
    when(() => progress.setLastPlayedLevel(any())).thenAnswer((_) async {});
    // Mağaza stoğu yok: Renk Kutusu / İpucu coin ile ödenir.
    when(
      () => progress.useBooster(
        any(),
        levelNumber: any(named: 'levelNumber'),
      ),
    ).thenAnswer((_) async => false);
    when(() => levels.getLevel(any())).thenAnswer(
      (_) async => HandmadeLevels.b09,
    );
  });

  GameBloc build() => GameBloc(levels, progress, feedback);

  blocTest<GameBloc, GameState>(
    'başarı: bölüm yüklenir, intro aşamasında Ready',
    build: build,
    act: (b) => b.add(const GameStarted(GameArgs.play(9))),
    expect: () => [
      isA<GameLoading>(),
      isA<GameReady>()
          .having((s) => s.phase, 'phase', GamePhase.intro)
          .having((s) => s.snapshot.levelNumber, 'level', 9)
          .having((s) => s.coins, 'coins', 350),
    ],
    verify: (_) => verify(() => progress.setLastPlayedLevel(9)).called(1),
  );

  blocTest<GameBloc, GameState>(
    'hata: bölüm okunamazsa Error',
    setUp: () => when(() => levels.getLevel(any())).thenThrow(Exception('x')),
    build: build,
    act: (b) => b.add(const GameStarted(GameArgs.play(9))),
    expect: () => [isA<GameLoading>(), isA<GameError>()],
  );

  blocTest<GameBloc, GameState>(
    'ipucu: coin yetmezse hintNoCoin, düşüm olmaz',
    setUp: () =>
        when(
          () => progress.spendCoins(
            any(),
            any(),
            levelNumber: any(named: 'levelNumber'),
          ),
        ).thenAnswer(
          (_) async => false,
        ),
    build: build,
    act: (b) async {
      b.add(const GameStarted(GameArgs.play(9)));
      await Future<void>.delayed(Duration.zero);
      b.add(const GameHintTapped());
    },
    skip: 2,
    expect: () => [
      isA<GameReady>().having((s) => s.phase, 'phase', GamePhase.hintNoCoin),
    ],
    verify: (_) => verify(
      () => progress.spendCoins(100, SpendReason.hint, levelNumber: 9),
    ).called(1),
  );

  blocTest<GameBloc, GameState>(
    'ipucu: coin varsa vurgu gösterilir ve oyun başlar',
    setUp: () =>
        when(
          () => progress.spendCoins(
            any(),
            any(),
            levelNumber: any(named: 'levelNumber'),
          ),
        ).thenAnswer(
          (_) async => true,
        ),
    build: () {
      when(() => feedback.onHint()).thenReturn(null);
      return build();
    },
    act: (b) async {
      b.add(const GameStarted(GameArgs.play(9)));
      await Future<void>.delayed(Duration.zero);
      b.add(const GameHintTapped());
    },
    skip: 2,
    expect: () => [
      isA<GameReady>()
          .having((s) => s.phase, 'phase', GamePhase.playing)
          .having((s) => s.snapshot.hint, 'hint', isNotNull),
    ],
  );

  blocTest<GameBloc, GameState>(
    'duraklat → devam: aşama geri döner',
    build: build,
    act: (b) async {
      b.add(const GameStarted(GameArgs.play(9)));
      await Future<void>.delayed(Duration.zero);
      b
        ..add(const GamePauseTapped())
        ..add(const GameCardClosed());
    },
    skip: 2,
    expect: () => [
      isA<GameReady>().having((s) => s.phase, 'phase', GamePhase.paused),
      isA<GameReady>().having((s) => s.phase, 'phase', GamePhase.intro),
    ],
  );
}
