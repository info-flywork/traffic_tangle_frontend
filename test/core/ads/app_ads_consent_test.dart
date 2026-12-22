import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:traffic_tangle/core/ads/app_ads.dart';
import 'package:traffic_tangle/core/ads/interstitial_pacing.dart';

import 'fake_ads.dart';

void main() {
  late bool consent;
  late List<PendingLoad<RewardedAd>> rewardedLoads;
  late List<PendingLoad<InterstitialAd>> interstitialLoads;
  late DateTime now;
  late AppAds ads;

  setUp(() {
    consent = true;
    rewardedLoads = [];
    interstitialLoads = [];
    now = DateTime(2026, 12, 22, 12);
    ads = AppAds.forTesting(
      canRequestAds: () async => consent,
      loadRewarded: (onLoaded, onFailed) =>
          rewardedLoads.add(PendingLoad(onLoaded, onFailed)),
      loadInterstitial: (onLoaded, onFailed) =>
          interstitialLoads.add(PendingLoad(onLoaded, onFailed)),
      pacing: InterstitialPacing(now: () => now),
    );
  });

  /// 1–6. bölümleri bitirir; 6. bölümde geçiş reklamı sırası gelir.
  Future<void> finishUntilDue() async {
    for (var level = 1; level <= 6; level++) {
      now = now.add(const Duration(minutes: 2));
      await ads.onLevelFinished(levelNumber: level);
    }
  }

  test('izin varken açılışta iki reklam da yüklenir', () async {
    await ads.applyConsent();

    expect(rewardedLoads, hasLength(1));
    expect(interstitialLoads, hasLength(1));
    rewardedLoads.single.onLoaded(FakeRewardedAd());
    expect(ads.rewardedReady.value, isTrue);
  });

  test('izin yoksa açılışta hiç reklam yüklenmez', () async {
    consent = false;
    await ads.applyConsent();

    expect(rewardedLoads, isEmpty);
    expect(interstitialLoads, isEmpty);
    expect(ads.rewardedReady.value, isFalse);
  });

  test('izin geri alınınca yüklü reklamlar atılır, düğme gizlenir', () async {
    await ads.applyConsent();
    final rewarded = FakeRewardedAd();
    final interstitial = FakeInterstitialAd();
    rewardedLoads.single.onLoaded(rewarded);
    interstitialLoads.single.onLoaded(interstitial);
    expect(ads.rewardedReady.value, isTrue);

    consent = false;
    await ads.applyConsent();

    expect(rewarded.disposed, isTrue);
    expect(interstitial.disposed, isTrue);
    expect(ads.rewardedReady.value, isFalse);
    expect(await ads.showRewarded(), isFalse);

    // sıra gelse de geçiş reklamı gösterilmez, yeni yükleme de yapılmaz
    await finishUntilDue();
    expect(interstitial.shows, 0);
    expect(rewardedLoads, hasLength(1));
    expect(interstitialLoads, hasLength(1));
  });

  test('geri alınmadan önce istenen reklam sonradan gelirse atılır', () async {
    await ads.applyConsent();
    consent = false;
    await ads.applyConsent();

    final lateRewarded = FakeRewardedAd();
    final lateInterstitial = FakeInterstitialAd();
    rewardedLoads.single.onLoaded(lateRewarded);
    interstitialLoads.single.onLoaded(lateInterstitial);

    expect(lateRewarded.disposed, isTrue);
    expect(lateInterstitial.disposed, isTrue);
    expect(ads.rewardedReady.value, isFalse);
    await finishUntilDue();
    expect(lateInterstitial.shows, 0);
  });

  test(
    'gizlilik formundan sonra durum yenilemesi hata verse de geri alma işler',
    () async {
      ads = AppAds.forTesting(
        canRequestAds: () async => consent,
        privacyOptionsStatus: () async => throw Exception('durum alınamadı'),
        loadRewarded: (onLoaded, onFailed) =>
            rewardedLoads.add(PendingLoad(onLoaded, onFailed)),
        loadInterstitial: (onLoaded, onFailed) =>
            interstitialLoads.add(PendingLoad(onLoaded, onFailed)),
        pacing: InterstitialPacing(now: () => now),
      );
      await ads.applyConsent();
      final rewarded = FakeRewardedAd();
      final interstitial = FakeInterstitialAd();
      rewardedLoads.single.onLoaded(rewarded);
      interstitialLoads.single.onLoaded(interstitial);
      expect(ads.rewardedReady.value, isTrue);

      consent = false;
      await ads.onPrivacyOptionsClosed();

      expect(rewarded.disposed, isTrue);
      expect(interstitial.disposed, isTrue);
      expect(ads.rewardedReady.value, isFalse);
      await finishUntilDue();
      expect(interstitial.shows, 0);
      expect(rewardedLoads, hasLength(1));
      expect(interstitialLoads, hasLength(1));
    },
  );

  test('izin yeniden verilince reklamlar yeniden yüklenir', () async {
    await ads.applyConsent();
    consent = false;
    await ads.applyConsent();

    consent = true;
    await ads.applyConsent();

    expect(rewardedLoads, hasLength(2));
    expect(interstitialLoads, hasLength(2));
    rewardedLoads.last.onLoaded(FakeRewardedAd());
    expect(ads.rewardedReady.value, isTrue);
  });
}
