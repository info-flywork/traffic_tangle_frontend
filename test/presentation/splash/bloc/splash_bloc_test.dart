import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:traffic_tangle/core/session/player_session.dart';
import 'package:traffic_tangle/core/sound/sound_manager.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';
import 'package:traffic_tangle/data/model/progress/saved_game.dart';
import 'package:traffic_tangle/data/model/settings/game_settings.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/data/repository/settings_repository.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_bloc.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_event.dart';
import 'package:traffic_tangle/presentation/splash/bloc/splash_state.dart';

class _MockProgress extends Mock implements ProgressRepository {}

class _MockSettings extends Mock implements SettingsRepository {}

class _MockSound extends Mock implements SoundManager {}

class _MockPlayer extends Mock implements PlayerSession {}

void main() {
  late _MockProgress progress;
  late _MockSettings settings;
  late _MockSound sound;
  late _MockPlayer player;

  setUp(() {
    progress = _MockProgress();
    settings = _MockSettings();
    sound = _MockSound();
    player = _MockPlayer();
    when(() => player.start()).thenAnswer((_) async {});
    when(() => sound.preload()).thenAnswer((_) async {});
    when(
      () => settings.watchSettings(),
    ).thenAnswer((_) => Stream.value(const GameSettings()));
    when(() => progress.getSavedGame()).thenAnswer((_) async => null);
  });

  blocTest<SplashBloc, SplashState>(
    'ilk kullanıcı: animasyon + yükleme bitince öğreticiye',
    build: () {
      when(
        () => progress.watchProgress(),
      ).thenAnswer((_) => Stream.value(const PlayerProgress()));
      return SplashBloc(progress, settings, sound, player);
    },
    act: (b) => b
      ..add(const SplashStarted())
      ..add(const SplashAnimationFinished()),
    expect: () => [const SplashAnimating(), isA<SplashReady>()],
    verify: (b) => expect((b.state as SplashReady).gameArgs, isNotNull),
  );

  blocTest<SplashBloc, SplashState>(
    'tutorialSeen + kayıt yok: şehre (gameArgs null)',
    build: () {
      when(() => progress.watchProgress()).thenAnswer(
        (_) => Stream.value(const PlayerProgress(tutorialSeen: true)),
      );
      return SplashBloc(progress, settings, sound, player);
    },
    act: (b) => b
      ..add(const SplashStarted())
      ..add(const SplashAnimationFinished()),
    expect: () => [const SplashAnimating(), const SplashReady()],
  );

  for (final (level, opens) in [(6, false), (7, true)]) {
    blocTest<SplashBloc, SplashState>(
      'yarım kalan bölüm $level, sıradaki 7: ${opens ? 'açılır' : 'açılmaz'}',
      build: () {
        when(() => progress.watchProgress()).thenAnswer(
          (_) => Stream.value(
            const PlayerProgress(tutorialSeen: true, highestUnlockedLevel: 7),
          ),
        );
        when(() => progress.getSavedGame()).thenAnswer(
          (_) async => SavedGame(
            levelNumber: level,
            board: const <String, dynamic>{},
            savedAt: DateTime(2026),
          ),
        );
        return SplashBloc(progress, settings, sound, player);
      },
      act: (b) => b
        ..add(const SplashStarted())
        ..add(const SplashAnimationFinished()),
      expect: () => [const SplashAnimating(), isA<SplashReady>()],
      verify: (b) => expect(
        (b.state as SplashReady).gameArgs?.levelNumber ??
            (b.state as SplashReady).gameArgs?.savedGame?.levelNumber,
        opens ? level : isNull,
      ),
    );
  }

  blocTest<SplashBloc, SplashState>(
    'yükleme hatası: şehre düşer',
    build: () {
      when(
        () => progress.watchProgress(),
      ).thenAnswer((_) => Stream.error(Exception('x')));
      return SplashBloc(progress, settings, sound, player);
    },
    act: (b) => b
      ..add(const SplashStarted())
      ..add(const SplashAnimationFinished()),
    expect: () => [const SplashAnimating(), const SplashReady()],
  );
}
