import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:traffic_tangle/data/model/settings/game_settings.dart';
import 'package:traffic_tangle/data/repository/settings_repository.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_bloc.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_event.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_state.dart';

class _MockRepo extends Mock implements SettingsRepository {}

void main() {
  late _MockRepo repo;

  setUp(() {
    repo = _MockRepo();
    when(() => repo.current).thenReturn(const GameSettings());
    when(() => repo.watchSettings()).thenAnswer((_) => const Stream.empty());
    when(
      () => repo.setSoundEffects(value: any(named: 'value')),
    ).thenAnswer((_) async {});
    when(
      () => repo.setVibration(value: any(named: 'value')),
    ).thenAnswer((_) async {});
  });

  blocTest<SettingsBloc, SettingsState>(
    'başlangıç: ayarlar ve sürümle Loaded',
    build: () => SettingsBloc(repo, versionLoader: () async => '1.0.0'),
    act: (b) => b.add(const SettingsStarted()),
    expect: () => [
      const SettingsLoaded(),
      const SettingsLoaded(version: '1.0.0'),
    ],
  );

  blocTest<SettingsBloc, SettingsState>(
    "ses anahtarı iyimser değişir ve repository'ye yazılır",
    build: () => SettingsBloc(repo, versionLoader: () async => ''),
    seed: () => const SettingsLoaded(),
    act: (b) => b.add(const SettingsSoundToggled()),
    expect: () => [
      const SettingsLoaded(settings: GameSettings(soundEffects: false)),
    ],
    verify: (_) => verify(() => repo.setSoundEffects(value: false)).called(1),
  );

  blocTest<SettingsBloc, SettingsState>(
    'titreşim anahtarı açılır',
    build: () => SettingsBloc(repo, versionLoader: () async => ''),
    seed: () => const SettingsLoaded(),
    act: (b) => b.add(const SettingsVibrationToggled()),
    expect: () => [
      const SettingsLoaded(settings: GameSettings(vibration: true)),
    ],
    verify: (_) => verify(() => repo.setVibration(value: true)).called(1),
  );

  blocTest<SettingsBloc, SettingsState>(
    'gizlilik dokunuşu sayacı artırır',
    build: () => SettingsBloc(repo, versionLoader: () async => ''),
    seed: () => const SettingsLoaded(),
    act: (b) => b.add(const SettingsPrivacyTapped()),
    expect: () => [const SettingsLoaded(openPrivacy: 1)],
  );
}
