import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// SDK'ya gitmeyen sahte ödüllü reklam.
class FakeRewardedAd extends Fake implements RewardedAd {
  bool disposed = false;

  @override
  Future<void> dispose() async => disposed = true;
}

/// SDK'ya gitmeyen sahte geçiş reklamı. [failToShow] ise ekrana gelmez.
class FakeInterstitialAd extends Fake implements InterstitialAd {
  FakeInterstitialAd({this.failToShow = false});

  final bool failToShow;
  bool disposed = false;
  int shows = 0;

  @override
  FullScreenContentCallback<InterstitialAd>? fullScreenContentCallback;

  @override
  Future<void> show() async {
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
    callback.onAdDismissedFullScreenContent?.call(this);
  }

  @override
  Future<void> dispose() async => disposed = true;
}

/// Bekleyen bir yükleme isteği: test, ne zaman biteceğini seçer.
class PendingLoad<T> {
  PendingLoad(this.onLoaded, this.onFailed);

  final void Function(T ad) onLoaded;
  final void Function(String message) onFailed;
}
