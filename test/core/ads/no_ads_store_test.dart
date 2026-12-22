import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traffic_tangle/core/ads/no_ads_store.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('varsayılan kapalı; açılınca kalıcı (yeniden açılışta da açık)',
      () async {
    final prefs = await SharedPreferences.getInstance();
    final store = NoAdsStore(prefs);
    expect(store.isActive, isFalse);
    await store.activate();
    expect(store.isActive, isTrue);
    expect(NoAdsStore(prefs).isActive, isTrue);
  });

  test('katalogdaki iki reklamsız paket tanınır', () {
    expect(NoAdsStore.productIds, {'tt_no_ads_v1', 'tt_no_ads_plus_v1'});
  });

  test('geri yüklemede reklamsız paket varsa bayrak açılır', () async {
    final store = NoAdsStore(await SharedPreferences.getInstance());
    expect(
      await store.applyOwnedProducts(['tt_gold_1000_v1', 'tt_no_ads_plus_v1']),
      isTrue,
    );
    expect(store.isActive, isTrue);
  });

  test('Play "ürün:plan" kimliği de tanınır', () async {
    final store = NoAdsStore(await SharedPreferences.getInstance());
    expect(await store.applyOwnedProducts(['tt_no_ads_v1:base']), isTrue);
    expect(store.isActive, isTrue);
  });

  test('reklamsız paket yoksa bayrak kapalı kalır', () async {
    final store = NoAdsStore(await SharedPreferences.getInstance());
    expect(await store.applyOwnedProducts(['tt_boost_v1']), isFalse);
    expect(await store.applyOwnedProducts(const []), isFalse);
    expect(store.isActive, isFalse);
  });
}
