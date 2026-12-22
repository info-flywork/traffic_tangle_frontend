import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traffic_tangle/core/ads/no_ads_store.dart';
import 'package:traffic_tangle/core/purchases/purchase_service.dart';
import 'package:traffic_tangle/data/model/settings/game_settings.dart';
import 'package:traffic_tangle/data/repository/settings_repository.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_bloc.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_event.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_state.dart';

class _MockRepo extends Mock implements SettingsRepository {}

class _MockPurchases extends Mock implements PurchaseService {}

void main() {
  late _MockRepo repo;
  late _MockPurchases purchases;
  late NoAdsStore noAds;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    noAds = NoAdsStore(await SharedPreferences.getInstance());
    repo = _MockRepo();
    purchases = _MockPurchases();
    when(() => repo.current).thenReturn(const GameSettings());
    when(() => repo.watchSettings()).thenAnswer((_) => const Stream.empty());
  });

  SettingsBloc build() => SettingsBloc(
    repo,
    versionLoader: () async => '',
    purchases: purchases,
    noAds: noAds,
  );

  blocTest<SettingsBloc, SettingsState>(
    'reklamsız paket geri yüklendi: yükleniyor → başarılı, bayrak açık',
    setUp: () => when(
      () => purchases.restoreProducts(),
    ).thenAnswer((_) async => {'tt_no_ads_v1'}),
    build: build,
    seed: SettingsLoaded.new,
    act: (b) => b.add(const SettingsRestoreTapped()),
    expect: () => const [
      SettingsLoaded(restoring: true),
      SettingsLoaded(
        restoreOutcome: RestoreOutcome.restored,
        restoreCount: 1,
      ),
    ],
    verify: (_) => expect(noAds.isActive, isTrue),
  );

  blocTest<SettingsBloc, SettingsState>(
    'geri yüklenecek bir şey yok: "bulunamadı", bayrak kapalı',
    setUp: () => when(
      () => purchases.restoreProducts(),
    ).thenAnswer((_) async => <String>{}),
    build: build,
    seed: SettingsLoaded.new,
    act: (b) => b.add(const SettingsRestoreTapped()),
    expect: () => const [
      SettingsLoaded(restoring: true),
      SettingsLoaded(restoreOutcome: RestoreOutcome.nothing, restoreCount: 1),
    ],
    verify: (_) => expect(noAds.isActive, isFalse),
  );

  blocTest<SettingsBloc, SettingsState>(
    'mağaza hatası: "yapılamadı"',
    setUp: () => when(
      () => purchases.restoreProducts(),
    ).thenThrow(Exception('ağ yok')),
    build: build,
    seed: SettingsLoaded.new,
    act: (b) => b.add(const SettingsRestoreTapped()),
    expect: () => const [
      SettingsLoaded(restoring: true),
      SettingsLoaded(restoreOutcome: RestoreOutcome.failed, restoreCount: 1),
    ],
    verify: (_) => expect(noAds.isActive, isFalse),
  );

  blocTest<SettingsBloc, SettingsState>(
    'sürerken ikinci dokunuş yok sayılır',
    build: build,
    seed: () => const SettingsLoaded(restoring: true),
    act: (b) => b.add(const SettingsRestoreTapped()),
    expect: () => const <SettingsState>[],
    verify: (_) => verifyNever(() => purchases.restoreProducts()),
  );
}
