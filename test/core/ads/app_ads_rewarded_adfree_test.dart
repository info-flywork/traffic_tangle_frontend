import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:traffic_tangle/core/ads/app_ads.dart';
import 'package:traffic_tangle/core/ads/interstitial_pacing.dart';

import 'fake_ads.dart';

/// Ödüllü reklamın SDK'ya gitmeyen sahtesi: [earn] ise "ödül kazanıldı"
/// bildirir, sonra kapanır; [failToShow] ise ekrana hiç gelmez.
class _ScriptedRewardedAd extends Fake implements RewardedAd {
  _ScriptedRewardedAd({this.earn = false, this.failToShow = false});

  final bool earn;
  final bool failToShow;
  bool disposed = false;
  int shows = 0;

  @override
  FullScreenContentCallback<RewardedAd>? fullScreenContentCallback;

  @override
  Future<void> show({
    required OnUserEarnedRewardCallback onUserEarnedReward,
  }) async {
    shows++;
    final callback = fullScreenContentCallback!;
    if (failToShow) {
      callback.onAdFailedToShowFullScreenContent?.call(
        this,
        AdError(0, 'test', 'gösterilemedi'),
      );
      return;
    }
    callback.onAdShowedFullScreenContent?.call(this);
    if (earn) onUserEarnedReward(this, RewardItem(1, 'can'));
    callback.onAdDismissedFullScreenContent?.call(this);
  }

  @override
  Future<void> dispose() async => disposed = true;
}

void main() {
  group('AppAds.showRewarded (SDK sahtesiyle)', () {
    late List<_ScriptedRewardedAd> queue;
    late AppAds ads;

    setUp(() {
      queue = [];
      ads = AppAds.forTesting(
        canRequestAds: () async => true,
        loadRewarded: (onLoaded, _) {
          if (queue.isNotEmpty) onLoaded(queue.removeAt(0));
        },
        loadInterstitial: (_, _) {},
      );
    });

    test('ödül kazanıldı bildirilirse true döner', () async {
      final ad = _ScriptedRewardedAd(earn: true);
      queue.add(ad);
      await ads.applyConsent();
      expect(ads.rewardedReady.value, isTrue);

      expect(await ads.showRewarded(), isTrue);
      expect(ad.disposed, isTrue);
    });

    test('reklam ödül verilmeden kapanırsa false döner', () async {
      final ad = _ScriptedRewardedAd();
      queue.add(ad);
      await ads.applyConsent();

      expect(await ads.showRewarded(), isFalse);
      expect(ad.disposed, isTrue);
    });

    test('reklam ekrana gelemezse false döner, ödül yok', () async {
      final ad = _ScriptedRewardedAd(failToShow: true);
      queue.add(ad);
      await ads.applyConsent();

      expect(await ads.showRewarded(), isFalse);
      expect(ad.disposed, isTrue);
    });

    test('hazır reklam yokken false döner ve düğme kapalıdır', () async {
      await ads.applyConsent();
      expect(ads.rewardedReady.value, isFalse);
      expect(await ads.showRewarded(), isFalse);
    });

    test('izlenen reklamın yerine yenisi yüklenir, düğme yeniden açılır',
        () async {
      queue.addAll([_ScriptedRewardedAd(earn: true), _ScriptedRewardedAd()]);
      await ads.applyConsent();
      await ads.showRewarded();
      expect(ads.rewardedReady.value, isTrue);
      expect(queue, isEmpty);
    });
  });

  group('AppAds reklamsız paket (adFree)', () {
    test('adFree açıkken 40 bölüm boyunca geçiş reklamı hiç gösterilmez',
        () async {
      var now = DateTime(2026, 12, 22, 12);
      final shown = <FakeInterstitialAd>[];
      final ads = AppAds.forTesting(
        canRequestAds: () async => true,
        loadRewarded: (_, _) {},
        loadInterstitial: (onLoaded, _) {
          final ad = FakeInterstitialAd();
          shown.add(ad);
          onLoaded(ad);
        },
        pacing: InterstitialPacing(now: () => now),
        adFree: () => true,
      );
      await ads.applyConsent();
      for (var level = 1; level <= 40; level++) {
        now = now.add(const Duration(minutes: 10));
        await ads.onLevelFinished(levelNumber: level);
      }
      expect(shown.every((a) => a.shows == 0), isTrue);
    });

    test('adFree kapalıyken aynı akışta reklam gösterilir (kontrol)', () async {
      var now = DateTime(2026, 12, 22, 12);
      final shown = <FakeInterstitialAd>[];
      final ads = AppAds.forTesting(
        canRequestAds: () async => true,
        loadRewarded: (_, _) {},
        loadInterstitial: (onLoaded, _) {
          final ad = FakeInterstitialAd();
          shown.add(ad);
          onLoaded(ad);
        },
        pacing: InterstitialPacing(now: () => now),
      );
      await ads.applyConsent();
      for (var level = 1; level <= 40; level++) {
        now = now.add(const Duration(minutes: 10));
        await ads.onLevelFinished(levelNumber: level);
      }
      expect(shown.fold<int>(0, (n, a) => n + a.shows), greaterThan(0));
    });

    test('adFree sonradan açılırsa (satın alma / geri yükleme) hemen geçerli',
        () async {
      var now = DateTime(2026, 12, 22, 12);
      var adFree = false;
      final shown = <FakeInterstitialAd>[];
      final ads = AppAds.forTesting(
        canRequestAds: () async => true,
        loadRewarded: (_, _) {},
        loadInterstitial: (onLoaded, _) {
          final ad = FakeInterstitialAd();
          shown.add(ad);
          onLoaded(ad);
        },
        pacing: InterstitialPacing(now: () => now),
        adFree: () => adFree,
      );
      await ads.applyConsent();
      for (var level = 1; level <= 6; level++) {
        now = now.add(const Duration(minutes: 5));
        await ads.onLevelFinished(levelNumber: level);
      }
      final before = shown.fold<int>(0, (n, a) => n + a.shows);
      expect(before, 1);

      adFree = true;
      for (var level = 7; level <= 30; level++) {
        now = now.add(const Duration(minutes: 5));
        await ads.onLevelFinished(levelNumber: level);
      }
      expect(shown.fold<int>(0, (n, a) => n + a.shows), before);
    });
  });
}
