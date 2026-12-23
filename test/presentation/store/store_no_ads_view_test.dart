import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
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
import 'package:traffic_tangle/presentation/store/view/store_view.dart';

class _MockPurchases extends Mock implements PurchaseService {}

/// Mağaza ekranı, iki "reklamsız" kart: fiyat mağazadan geldiğinde kart
/// önizleme değil gerçek satın alma kartıdır (bundles.dart `preview`).
void main() {
  late _MockPurchases purchases;
  late NoAdsStore noAds;
  late ProgressRepository progress;
  late StoreBloc bloc;

  final noAdsPack = StoreCatalog.bundles.singleWhere(
    (p) => p.id == 'tt_no_ads_v1',
  );
  final noAdsPlus = StoreCatalog.bundles.singleWhere(
    (p) => p.id == 'tt_no_ads_plus_v1',
  );
  // Sahte fiyatlar: katalogdaki etiketle karışmasın.
  const packPrice = 'SAHTE 111';
  const plusPrice = 'SAHTE 222';

  setUpAll(() {
    registerFallbackValue(<String>[]);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SharedPrefManager.instance.init();
    progress = ProgressRepository(
      SharedPrefManager.instance,
      LevelRepository(loadAsset: (p) => File(p).readAsString()),
      LocalProgressRemote(),
    );
    noAds = NoAdsStore(SharedPrefManager.instance.prefs);
    purchases = _MockPurchases();
    final all = [
      ...StoreCatalog.bundles,
      ...StoreCatalog.goldPacks,
      ...StoreCatalog.coinPacks,
    ];
    when(() => purchases.productPrices(any())).thenAnswer(
      (_) async => {
        for (final p in all) p.id: 'SAHTE-${p.id}',
        noAdsPack.id: packPrice,
        noAdsPlus.id: plusPrice,
      },
    );
    when(
      () => purchases.purchaseProduct(any()),
    ).thenAnswer((_) async => ProductPurchaseOutcome.purchased);
  });

  // Fiyat yüklenince ekranda biten bir animasyon yok (pumpAndSettle bitmez);
  // sabit sayıda kare çizilir.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 15; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpStore(WidgetTester t, {bool priced = true}) async {
    // Bloc testin içinde kurulur: setUp'ta kurulursa olayları sahte saatin
    // dışında kalır ve pump ile ilerlemez.
    bloc = StoreBloc(progress, purchases, noAds: noAds);
    // Kapanış beklenmez: abonelik iptali sahte saatte kaldığı için bitmez.
    addTearDown(() => unawaited(bloc.close()));
    await t.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(value: bloc, child: const StoreView()),
      ),
    );
    bloc.add(const StoreStarted());
    await settle(t);
    expect(
      bloc.state.prices.isNotEmpty,
      priced,
      reason: 'sahte fiyatlar beklendiği gibi değil',
    );
  }

  testWidgets('iki reklamsız kart görünür, fiyatlı ve "Yakında" yok', (
    t,
  ) async {
    await pumpStore(t);
    expect(find.text('Reklamları Kaldır'), findsOneWidget);
    expect(find.text('Reklamsız Paket'), findsOneWidget);
    expect(find.text(packPrice), findsWidgets);
    expect(find.text(plusPrice), findsWidgets);
    // Katalogdaki önizleme etiketi yerine mağaza fiyatı görünür.
    expect(find.text(noAdsPack.priceLabel), findsNothing);
    expect(find.text(noAdsPlus.priceLabel), findsNothing);
    expect(find.text('Yakında'), findsNothing);
    expect(find.text('store.coming_soon'), findsNothing);
    expect(find.textContaining('henüz satışta değil'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('"Reklamları Kaldır" karta dokununca doğru ürün satın alınır', (
    t,
  ) async {
    await pumpStore(t);
    await t.tap(find.text('Reklamları Kaldır'));
    await settle(t);
    verify(() => purchases.purchaseProduct('tt_no_ads_v1')).called(1);
    verifyNever(() => purchases.purchaseProduct('tt_no_ads_plus_v1'));
    expect(find.textContaining('henüz satışta değil'), findsNothing);
    expect(noAds.isActive, isTrue);
  });

  testWidgets('"Reklamsız Paket" karta dokununca doğru ürün satın alınır', (
    t,
  ) async {
    await pumpStore(t);
    await t.tap(find.text('Reklamsız Paket'));
    await settle(t);
    verify(() => purchases.purchaseProduct('tt_no_ads_plus_v1')).called(1);
    verifyNever(() => purchases.purchaseProduct('tt_no_ads_v1'));
    expect(find.textContaining('henüz satışta değil'), findsNothing);
    expect(noAds.isActive, isTrue);
    expect(progress.current.coins, greaterThanOrEqualTo(2200));
  });

  testWidgets('satın alma iptal edilirse bayrak açılmaz', (t) async {
    when(
      () => purchases.purchaseProduct(any()),
    ).thenAnswer((_) async => ProductPurchaseOutcome.cancelled);
    await pumpStore(t);
    await t.tap(find.text('Reklamları Kaldır'));
    await settle(t);
    verify(() => purchases.purchaseProduct('tt_no_ads_v1')).called(1);
    expect(noAds.isActive, isFalse);
  });

  testWidgets('fiyat gelmezse kart önizleme olur, satın alma çağrılmaz', (
    t,
  ) async {
    when(() => purchases.productPrices(any())).thenAnswer((_) async => {});
    await pumpStore(t, priced: false);
    await t.tap(find.text('Reklamları Kaldır'));
    await settle(t);
    expect(find.textContaining('henüz satışta değil'), findsOneWidget);
    verifyNever(() => purchases.purchaseProduct(any()));
    expect(noAds.isActive, isFalse);
  });
}
