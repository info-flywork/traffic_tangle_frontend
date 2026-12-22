import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/ads/app_ads.dart';
import 'package:traffic_tangle/core/ads/interstitial_pacing.dart';

import 'fake_ads.dart';

void main() {
  late List<FakeInterstitialAd> queue;
  late DateTime now;
  late InterstitialPacing pacing;
  late AppAds ads;

  setUp(() {
    queue = [];
    now = DateTime(2026, 12, 22, 12);
    pacing = InterstitialPacing(now: () => now);
    ads = AppAds.forTesting(
      canRequestAds: () async => true,
      loadRewarded: (_, _) {},
      // her istekte kuyruktaki sıradaki reklam hemen yüklenir
      loadInterstitial: (onLoaded, _) {
        if (queue.isNotEmpty) onLoaded(queue.removeAt(0));
      },
      pacing: pacing,
    );
  });

  Future<void> finish(int level) async {
    now = now.add(const Duration(minutes: 2));
    await ads.onLevelFinished(levelNumber: level);
  }

  test('gösterilen reklam sayacı sıfırlar', () async {
    final ad = FakeInterstitialAd();
    queue.add(ad);
    await ads.applyConsent();

    for (var level = 1; level <= 6; level++) {
      await finish(level);
    }

    expect(ad.shows, 1);
    expect(pacing.levelsSince, 0);
  });

  test('ekrana gelemeyen reklam sayacı değiştirmez', () async {
    final failing = FakeInterstitialAd(failToShow: true);
    final next = FakeInterstitialAd();
    queue.addAll([failing, next]);
    await ads.applyConsent();

    for (var level = 1; level <= 6; level++) {
      await finish(level);
    }

    expect(failing.shows, 1);
    expect(failing.disposed, isTrue);
    expect(pacing.levelsSince, 6, reason: 'sayaç sıfırlanmamalı');

    // 3 bölüm / 3 dk beklemeden sıradaki bölümde yeniden denenir
    await finish(7);
    expect(next.shows, 1);
    expect(pacing.levelsSince, 0);
  });

  test('ilk 5 bölümde reklam gösterilmez', () async {
    final ad = FakeInterstitialAd();
    queue.add(ad);
    await ads.applyConsent();

    for (var level = 1; level <= 5; level++) {
      await finish(level);
    }

    expect(ad.shows, 0);
    expect(pacing.levelsSince, 5);
  });
}
