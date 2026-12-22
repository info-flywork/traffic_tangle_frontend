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

class _MockRepo extends Mock implements SettingsRepository {}

class _MockPurchases extends Mock implements PurchaseService {}

/// Ekranda görünen mesajı uçtan uca dener: satıra dokun → mağaza cevabı →
/// bildirim yazısı. Çeviri yüklenmediği için yazı anahtar olarak görünür
/// (örn. `settings.restore_success`); anahtarların karşılığı en.json'dadır.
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
      MaterialApp(
        home: BlocProvider.value(value: bloc, child: const SettingsView()),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('settings.restore_label'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 500));
  }

  Future<void> drain(WidgetTester t) => t.pump(const Duration(seconds: 6));

  testWidgets('başarı: "geri yüklendi" yazısı çıkar, "yakında" çıkmaz', (
    t,
  ) async {
    when(
      () => purchases.restoreProducts(),
    ).thenAnswer((_) async => {'tt_no_ads_v1'});
    await pumpAndTapRestore(t);
    expect(find.text('settings.restore_success'), findsOneWidget);
    expect(find.text('settings.restore_nothing'), findsNothing);
    expect(find.text('settings.restore_failed'), findsNothing);
    expect(find.text('store.coming_soon'), findsNothing);
    expect(noAds.isActive, isTrue);
    await drain(t);
  });

  testWidgets('boş: "bulunamadı" yazısı çıkar', (t) async {
    when(() => purchases.restoreProducts()).thenAnswer((_) async => <String>{});
    await pumpAndTapRestore(t);
    expect(find.text('settings.restore_nothing'), findsOneWidget);
    expect(find.text('settings.restore_success'), findsNothing);
    expect(find.text('store.coming_soon'), findsNothing);
    expect(noAds.isActive, isFalse);
    await drain(t);
  });

  testWidgets('hata: "yapılamadı" yazısı çıkar', (t) async {
    when(() => purchases.restoreProducts()).thenThrow(Exception('ağ yok'));
    await pumpAndTapRestore(t);
    expect(find.text('settings.restore_failed'), findsOneWidget);
    expect(find.text('settings.restore_success'), findsNothing);
    expect(find.text('store.coming_soon'), findsNothing);
    expect(noAds.isActive, isFalse);
    await drain(t);
  });
}
