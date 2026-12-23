import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traffic_tangle/core/ads/no_ads_store.dart';
import 'package:traffic_tangle/core/purchases/purchase_service.dart';
import 'package:traffic_tangle/data/model/settings/game_settings.dart';
import 'package:traffic_tangle/data/repository/settings_repository.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_bloc.dart';
import 'package:traffic_tangle/presentation/settings/bloc/settings_event.dart';
import 'package:traffic_tangle/presentation/settings/view/settings_view.dart';

const okMsg = 'Satın alımların geri yüklendi. Reklamsız oyun açık.';
const noneMsg = 'Geri yüklenecek bir satın alım bulunamadı.';
const failMsg =
    'Geri yükleme yapılamadı. İnternetini kontrol edip tekrar dene.';

/// Uygulamanın tek çeviri dosyası assets/translations/en.json (içeriği
/// Türkçe) diskten okunur.
class _FileAssetLoader extends AssetLoader {
  const _FileAssetLoader();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      jsonDecode(File('$path/${locale.languageCode}.json').readAsStringSync())
          as Map<String, dynamic>;
}

class _MockRepo extends Mock implements SettingsRepository {}

class _MockPurchases extends Mock implements PurchaseService {}

/// Ekranda görünen mesajı uçtan uca dener: satıra dokun → mağaza cevabı →
/// bildirim yazısı. Türkçe çeviriler en.json dosyasından yüklenir ve ekrandaki
/// gerçek cümleler doğrulanır.
void main() {
  late _MockRepo repo;
  late _MockPurchases purchases;
  late NoAdsStore noAds;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    EasyLocalization.logger.enableBuildModes = [];
    await EasyLocalization.ensureInitialized();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    noAds = NoAdsStore(await SharedPreferences.getInstance());
    repo = _MockRepo();
    purchases = _MockPurchases();
    when(() => repo.current).thenReturn(const GameSettings());
    when(() => repo.watchSettings()).thenAnswer((_) => const Stream.empty());
  });

  Future<void> pumpAndTapRestore(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final bloc = SettingsBloc(
      repo,
      versionLoader: () async => '1.0',
      purchases: purchases,
      noAds: noAds,
    )..add(const SettingsStarted());
    addTearDown(bloc.close);
    await t.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('en')],
        fallbackLocale: const Locale('en'),
        startLocale: const Locale('en'),
        path: 'assets/translations',
        assetLoader: const _FileAssetLoader(),
        child: Builder(
          builder: (context) => MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            home: BlocProvider.value(value: bloc, child: const SettingsView()),
          ),
        ),
      ),
    );
    // Çeviriler asenkron yüklenir; ekran gelene kadar gerçek zamanda bekle.
    for (
      var i = 0;
      i < 100 && find.byType(SettingsView).evaluate().isEmpty;
      i++
    ) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await t.pump();
    }
    await t.pumpAndSettle();
    await t.tap(find.text('Satın Alımları Geri\u00a0Yükle'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 500));
  }

  Future<void> drain(WidgetTester t) => t.pump(const Duration(seconds: 6));

  for (final id in ['tt_no_ads_v1', 'tt_no_ads_plus_v1']) {
    testWidgets(
      'başarı ($id): "geri yüklendi" yazısı çıkar, "yakında" çıkmaz',
      (
        t,
      ) async {
        when(
          () => purchases.restoreProducts(),
        ).thenAnswer((_) async => {id});
        await pumpAndTapRestore(t);
        expect(find.text(okMsg), findsOneWidget);
        expect(find.text(noneMsg), findsNothing);
        expect(find.text(failMsg), findsNothing);
        expect(find.text('Yakında'), findsNothing);
        expect(noAds.isActive, isTrue);
        await drain(t);
      },
    );
  }

  testWidgets('boş: "bulunamadı" yazısı çıkar', (t) async {
    when(() => purchases.restoreProducts()).thenAnswer((_) async => <String>{});
    await pumpAndTapRestore(t);
    expect(find.text(noneMsg), findsOneWidget);
    expect(find.text(okMsg), findsNothing);
    expect(find.text('Yakında'), findsNothing);
    expect(noAds.isActive, isFalse);
    await drain(t);
  });

  testWidgets('hata: "yapılamadı" yazısı çıkar', (t) async {
    when(() => purchases.restoreProducts()).thenThrow(Exception('ağ yok'));
    await pumpAndTapRestore(t);
    expect(find.text(failMsg), findsOneWidget);
    expect(find.text(okMsg), findsNothing);
    expect(find.text('Yakında'), findsNothing);
    expect(noAds.isActive, isFalse);
    await drain(t);
  });
}
