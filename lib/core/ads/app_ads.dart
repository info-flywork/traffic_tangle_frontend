import 'dart:async';
import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:traffic_tangle/core/ads/interstitial_pacing.dart';
import 'package:traffic_tangle/core/utils/constants/string_constants.dart';

/// AdMob: ödüllü ve geçiş reklamları (Block Knock'taki AppAds örnek alındı).
///
/// Açılış sırası: UMP rıza formu (AB / İngiltere / İsviçre) → iOS takip izni
/// (ATT) → SDK başlatma → reklamlar önceden yüklenir. Debug / profile
/// derlemede Google test kimlikleri, yalnız release derlemede gerçek
/// kimlikler kullanılır. Mock modunda ve testlerde reklam yoktur.
class AppAds {
  AppAds._();

  static final AppAds instance = AppAds._();

  /// Reklam sistemi bu ortamda var mı (gerçek cihaz / simülatör, mock ve
  /// test değil).
  static bool get supported =>
      !kIsWeb &&
      (!StringConstants.useMock || _adsInMock) &&
      (Platform.isIOS || Platform.isAndroid) &&
      !Platform.environment.containsKey('FLUTTER_TEST');

  /// Yalnız geliştirme: mock modunda test reklamlarını denemek için
  /// `--dart-define=ADS_IN_MOCK=true`.
  static const bool _adsInMock = bool.fromEnvironment('ADS_IN_MOCK');

  // --- reklam birimleri (admob-bilgileri.md) ---

  static String get _rewardedId => Platform.isIOS
      ? (kReleaseMode
            ? 'ca-app-pub-4582165392746789/4998306961'
            : 'ca-app-pub-3940256099942544/1712485313')
      : (kReleaseMode
            ? 'ca-app-pub-4582165392746789/3006568448'
            : 'ca-app-pub-3940256099942544/5224354917');

  static String get _interstitialId => Platform.isIOS
      ? (kReleaseMode
            ? 'ca-app-pub-4582165392746789/2372143620'
            : 'ca-app-pub-3940256099942544/4411468910')
      : (kReleaseMode
            ? 'ca-app-pub-4582165392746789/9647998411'
            : 'ca-app-pub-3940256099942544/1033173712');

  /// Geçiş reklamı sıklık kuralı (6. bölümden itibaren, 3 bölüm + 3 dk).
  final InterstitialPacing pacing = InterstitialPacing();

  /// Reklamsız paket alındı mı (main'de NoAdsStore'a bağlanır).
  bool Function() _adFree = () => false;

  bool _started = false;
  bool _ready = false;
  RewardedAd? _rewarded;
  InterstitialAd? _interstitial;
  bool _loadingRewarded = false;
  bool _loadingInterstitial = false;

  /// Ödüllü reklam gösterilebilir mi (butonlar buna göre görünür).
  final ValueNotifier<bool> rewardedReady = ValueNotifier(false);

  /// Ayarlardaki "Gizlilik seçenekleri" satırı görünsün mü.
  final ValueNotifier<bool> privacyOptionsRequired = ValueNotifier(false);

  /// Uygulama ekranı açıldıktan sonra bir kez çağrılır.
  Future<void> start({bool Function()? adFree}) async {
    if (adFree != null) _adFree = adFree;
    if (_started || !supported) return;
    _started = true;
    try {
      await _gatherConsent();
      if (Platform.isIOS) await _requestTracking();
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await _initialize();
    } on Object catch (e) {
      debugPrint('reklam başlatılamadı: $e');
    }
  }

  Future<void> _initialize() async {
    await MobileAds.instance.initialize();
    _ready = true;
    _loadRewarded();
    _loadInterstitial();
  }

  Future<void> _gatherConsent() async {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((error) {
          if (error != null) debugPrint('rıza formu: ${error.message}');
          if (!done.isCompleted) done.complete();
        });
      },
      (error) {
        debugPrint('rıza bilgisi alınamadı: ${error.message}');
        if (!done.isCompleted) done.complete();
      },
    );
    await done.future;
    await _refreshPrivacyOptions();
  }

  Future<void> _refreshPrivacyOptions() async {
    final status = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus();
    privacyOptionsRequired.value =
        status == PrivacyOptionsRequirementStatus.required;
  }

  Future<void> _requestTracking() async {
    try {
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status == TrackingStatus.notDetermined) {
        // izin penceresi uygulama tamamen açıkken çıkmalı
        await Future<void>.delayed(const Duration(milliseconds: 400));
        await AppTrackingTransparency.requestTrackingAuthorization();
      }
    } on Object catch (e) {
      debugPrint('takip izni: $e');
    }
  }

  /// Ayarlardaki "Gizlilik seçenekleri": rızayı sonradan değiştirme.
  Future<void> showPrivacyOptions() async {
    if (!supported) return;
    final done = Completer<void>();
    await ConsentForm.showPrivacyOptionsForm((error) {
      if (error != null) debugPrint('gizlilik formu: ${error.message}');
      if (!done.isCompleted) done.complete();
    });
    await done.future;
    await _refreshPrivacyOptions();
    // rıza yeni verildiyse reklamlar şimdi başlar
    if (!_ready && await ConsentInformation.instance.canRequestAds()) {
      await _initialize();
    }
  }

  // --- ödüllü ---

  void _loadRewarded() {
    if (!_ready || _rewarded != null || _loadingRewarded) return;
    _loadingRewarded = true;
    unawaited(
      RewardedAd.load(
        adUnitId: _rewardedId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _loadingRewarded = false;
            _rewarded = ad;
            rewardedReady.value = true;
          },
          onAdFailedToLoad: (error) {
            _loadingRewarded = false;
            debugPrint('ödüllü reklam yüklenemedi: ${error.message}');
            // bir süre sonra yeniden dene
            Timer(const Duration(seconds: 30), _loadRewarded);
          },
        ),
      ),
    );
  }

  /// Ödüllü reklamı gösterir. Ödül yalnız SDK "ödül kazanıldı"
  /// (onUserEarnedReward) deyince verilir: true döner. Reklam hazır değilse
  /// ya da yarıda kapatılırsa false. Reklamsız pakette de açıktır.
  Future<bool> showRewarded() async {
    final ad = _rewarded;
    if (ad == null) return false;
    _rewarded = null;
    rewardedReady.value = false;
    var earned = false;
    final closed = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        unawaited(ad.dispose());
        if (!closed.isCompleted) closed.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('ödüllü reklam gösterilemedi: ${error.message}');
        unawaited(ad.dispose());
        if (!closed.isCompleted) closed.complete();
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    await closed.future;
    _loadRewarded();
    return earned;
  }

  // --- geçiş ---

  void _loadInterstitial() {
    if (!_ready || _interstitial != null || _loadingInterstitial) return;
    _loadingInterstitial = true;
    unawaited(
      InterstitialAd.load(
        adUnitId: _interstitialId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _loadingInterstitial = false;
            _interstitial = ad;
          },
          onAdFailedToLoad: (error) {
            _loadingInterstitial = false;
            debugPrint('geçiş reklamı yüklenemedi: ${error.message}');
            Timer(const Duration(seconds: 60), _loadInterstitial);
          },
        ),
      ),
    );
  }

  /// Bölüm bittiğinde (sonuç ekranından devam ederken) çağrılır. Sıklık
  /// kuralı uygunsa geçiş reklamını gösterir ve kapanmasını bekler.
  /// [levelNumber]: biten bölüm.
  Future<void> onLevelFinished({required int levelNumber}) async {
    final due = pacing.onLevelFinished(
      levelNumber: levelNumber,
      noAds: _adFree(),
    );
    if (!due || !_ready) return;
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    _interstitial = null;
    final closed = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        unawaited(ad.dispose());
        if (!closed.isCompleted) closed.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        unawaited(ad.dispose());
        if (!closed.isCompleted) closed.complete();
      },
    );
    pacing.markShown();
    await ad.show();
    await closed.future;
    _loadInterstitial();
  }
}
