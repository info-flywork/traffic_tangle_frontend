import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';
import 'package:traffic_tangle/data/model/world/world.dart';
import 'package:traffic_tangle/data/repository/level_repository.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/presentation/section_select/bloc/section_select_bloc.dart';
import 'package:traffic_tangle/presentation/section_select/bloc/section_select_event.dart';
import 'package:traffic_tangle/presentation/section_select/bloc/section_select_state.dart';

class _MockLevels extends Mock implements LevelRepository {}

class _MockProgress extends Mock implements ProgressRepository {}

const _worlds = [
  World(number: 1, name: 'Güneşli Kasaba', firstLevel: 1),
  World(number: 2, name: 'Liman', firstLevel: 51),
];

const _progress = PlayerProgress(
  completedLevels: [1, 2, 3],
  highestUnlockedLevel: 4,
  lastPlayedLevel: 51,
);

void main() {
  late _MockLevels levels;
  late _MockProgress progress;

  setUp(() {
    levels = _MockLevels();
    progress = _MockProgress();
    when(() => levels.listWorlds()).thenAnswer((_) async => _worlds);
  });

  blocTest<SectionSelectBloc, SectionSelectState>(
    'başarı: son oynanan bölümün dünyasıyla Loaded',
    setUp: () => when(
      () => progress.watchProgress(),
    ).thenAnswer((_) => Stream.value(_progress)),
    build: () => SectionSelectBloc(levels, progress),
    act: (b) => b.add(const SectionSelectStarted()),
    expect: () => [
      isA<SectionSelectLoaded>()
          .having((s) => s.worldIndex, 'worldIndex', 1)
          .having((s) => s.statusOf(3), 'done', LevelTileStatus.completed)
          .having((s) => s.statusOf(4), 'open', LevelTileStatus.open)
          .having((s) => s.statusOf(5), 'locked', LevelTileStatus.locked),
    ],
  );

  blocTest<SectionSelectBloc, SectionSelectState>(
    'hata: ilerleme okunamazsa Error',
    setUp: () => when(
      () => progress.watchProgress(),
    ).thenAnswer((_) => Stream.error(Exception('x'))),
    build: () => SectionSelectBloc(levels, progress),
    act: (b) => b.add(const SectionSelectStarted()),
    expect: () => [const SectionSelectError()],
  );

  blocTest<SectionSelectBloc, SectionSelectState>(
    'kilitli karo → locked nav, açık karo → play nav',
    setUp: () => when(
      () => progress.watchProgress(),
    ).thenAnswer((_) => Stream.value(_progress)),
    build: () => SectionSelectBloc(levels, progress),
    act: (b) async {
      b.add(const SectionSelectStarted());
      await Future<void>.delayed(Duration.zero);
      b
        ..add(const SectionSelectLevelTapped(9))
        ..add(const SectionSelectLevelTapped(4));
    },
    skip: 1,
    expect: () => [
      isA<SectionSelectLoaded>().having(
        (s) => s.nav?.kind,
        'nav',
        SectionSelectNavKind.locked,
      ),
      isA<SectionSelectLoaded>().having((s) => s.nav, 'cleared', isNull),
      isA<SectionSelectLoaded>().having(
        (s) => s.nav?.kind,
        'nav',
        SectionSelectNavKind.play,
      ),
      isA<SectionSelectLoaded>().having((s) => s.nav, 'cleared', isNull),
    ],
  );

  blocTest<SectionSelectBloc, SectionSelectState>(
    'geçilmiş bölüm açılmaz',
    setUp: () => when(
      () => progress.watchProgress(),
    ).thenAnswer((_) => Stream.value(_progress)),
    build: () => SectionSelectBloc(levels, progress),
    act: (b) async {
      b.add(const SectionSelectStarted());
      await Future<void>.delayed(Duration.zero);
      b.add(const SectionSelectLevelTapped(3));
    },
    skip: 1,
    expect: () => <SectionSelectState>[],
  );
}
