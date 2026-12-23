import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traffic_tangle/core/ads/no_ads_store.dart';
import 'package:traffic_tangle/core/managers/shared_pref_manager.dart';
import 'package:traffic_tangle/core/purchases/purchase_service.dart';
import 'package:traffic_tangle/data/repository/level_repository.dart';
import 'package:traffic_tangle/data/repository/progress_remote.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/domain/store/store_catalog.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_bloc.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_event.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_state.dart';

void main() {
  late ProgressRepository progress;
  late NoAdsStore noAds;
  late MockPurchaseService purchases;

  final noAdsPack = StoreCatalog.bundles.singleWhere(
    (p) => p.id == 'tt_no_ads_v1',
  );
  final noAdsPlus = StoreCatalog.bundles.singleWhere(
    (p) => p.id == 'tt_no_ads_plus_v1',
  );
  final prices = {noAdsPack.id: '₺499,99', noAdsPlus.id: '₺799,99'};

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SharedPrefManager.instance.init();
    progress = ProgressRepository(
      SharedPrefManager.instance,
      LevelRepository(loadAsset: (p) => File(p).readAsString()),
      LocalProgressRemote(),
    );
    noAds = NoAdsStore(SharedPrefManager.instance.prefs);
    purchases = MockPurchaseService();
  });

  blocTest<StoreBloc, StoreState>(
    '"Reklamları Kaldır" artık satın alınır ve bayrak kalıcı açılır',
    build: () => StoreBloc(progress, purchases, noAds: noAds),
    seed: () => StoreState(progress: progress.current, prices: prices),
    act: (b) => b.add(StoreProductBought(noAdsPack)),
    verify: (b) {
      expect(b.state.result, isA<StoreCoinsAdded>());
      expect(noAds.isActive, isTrue);
      expect(NoAdsStore(SharedPrefManager.instance.prefs).isActive, isTrue);
    },
  );

  blocTest<StoreBloc, StoreState>(
    '"Reklamsız Paket" altınları ekler ve bayrağı açar',
    build: () => StoreBloc(progress, purchases, noAds: noAds),
    seed: () => StoreState(progress: progress.current, prices: prices),
    act: (b) => b.add(StoreProductBought(noAdsPlus)),
    verify: (b) {
      expect(noAds.isActive, isTrue);
      expect(b.state.progress.coins, greaterThanOrEqualTo(2200));
    },
  );

  blocTest<StoreBloc, StoreState>(
    'mağaza fiyatı gelmediyse satın alma açılmaz, bayrak kapalı',
    build: () => StoreBloc(progress, purchases, noAds: noAds),
    seed: () => StoreState(progress: progress.current),
    act: (b) => b.add(StoreProductBought(noAdsPack)),
    expect: () => [
      isA<StoreState>().having(
        (s) => s.result,
        'result',
        const StorePurchaseFailed(unavailable: true),
      ),
    ],
    verify: (_) => expect(noAds.isActive, isFalse),
  );

  blocTest<StoreBloc, StoreState>(
    'coin paketi reklamsız bayrağını açmaz',
    build: () => StoreBloc(progress, purchases, noAds: noAds),
    seed: () => StoreState(
      progress: progress.current,
      prices: {StoreCatalog.goldPacks.first.id: 'TRY 1000'},
    ),
    act: (b) => b.add(StoreProductBought(StoreCatalog.goldPacks.first)),
    verify: (_) => expect(noAds.isActive, isFalse),
  );

  test('satın alınan reklamsız paket geri yüklemede bulunur', () async {
    await purchases.purchaseProduct(noAdsPack.id);
    final fresh = NoAdsStore(SharedPrefManager.instance.prefs);
    expect(
      await fresh.applyOwnedProducts(await purchases.restoreProducts()),
      isTrue,
    );
  });
}
