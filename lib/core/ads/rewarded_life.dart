import 'package:traffic_tangle/core/ads/app_ads.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';

/// "Reklam izle, 1 can kazan". Can yalnız reklam sonuna kadar izlenip SDK
/// "ödül kazanıldı" dediğinde verilir; yarıda kapanırsa verilmez.
class RewardedLife {
  RewardedLife(this._progress, {Future<bool> Function()? showAd})
    : _showAd = showAd ?? AppAds.instance.showRewarded;

  final ProgressRepository _progress;
  final Future<bool> Function() _showAd;

  /// Reklamı gösterir; ödül kazanıldıysa +1 can ekler ve true döner.
  Future<bool> claim() async {
    if (!await _showAd()) return false;
    await _progress.gainLife();
    return true;
  }
}
