import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:traffic_tangle/core/utils/constants/string_constants.dart';

/// Uygulamanın tek "internet var mı?" kaynağı (çevrimdışı şerit / ekran,
/// senkron, bekleyen değişiklik kuyruğu bunu dinler).
///
/// **İnternet varken ASLA çevrimdışı görünmez** (kullanıcı kararı 2026-10-21).
/// Telefonun bağlantı sinyali (connectivity_plus) tek başına güvenilmez:
/// açılışta, arka plandan dönüşte, Wi-Fi ↔ mobil veri geçişinde bir an "yok"
/// der; ayrıca ağa bağlı olmak internete ulaşmak demek değildir. Bu yüzden:
/// - Başlangıç durumu **çevrimiçi**; kanıt olmadan çevrimdışı olunmaz.
/// - Şüphe (sinyal "yok" ya da istek ağ hatası) [grace] (3 sn) sürmeden
///   bakılmaz; sinyal bu sürede dönerse hiçbir şey olmaz.
/// - Süre dolunca yoklama: kendi backend'imiz + bağımsız iki adres paralel
///   denenir; HERHANGİ biri cevap verirse (durum kodu ne olursa olsun) internet
///   var. Yalnızca hepsi ulaşılamazsa çevrimdışı.
/// - Uygulama öne geldikten sonraki [resumeGrace] (2 sn) içinde şüphe
///   başlamaz.
/// - Herhangi bir istek cevap aldığı an ([reportSuccess]) çevrimiçi —
///   beklemeden.
/// - Çevrimdışıyken arka planda artan aralıklarla (5 → 30 sn) yeniden bakılır.
class NetworkStatus with WidgetsBindingObserver {
  NetworkStatus({
    Stream<bool>? linkDown,
    Future<bool> Function()? probe,
    this.grace = const Duration(seconds: 3),
    this.resumeGrace = const Duration(seconds: 2),
    this.recheck = const [
      Duration(seconds: 5),
      Duration(seconds: 10),
      Duration(seconds: 20),
      Duration(seconds: 30),
    ],
  }) : _linkDownSource = linkDown,
       _probe = probe ?? defaultProbe;

  /// Uygulama genelinde tek örnek (DI de bunu kaydeder).
  static final NetworkStatus instance = NetworkStatus();

  final Stream<bool>? _linkDownSource;
  final Future<bool> Function() _probe;
  final Duration grace;
  final Duration resumeGrace;
  final List<Duration> recheck;

  final ValueNotifier<bool> _offline = ValueNotifier(false);
  // sync: olay durum değiştiği anda (aynı karede) dinleyicilere ulaşır
  final StreamController<void> _reconnected = StreamController.broadcast(
    sync: true,
  );
  StreamSubscription<bool>? _linkSub;
  Timer? _suspectTimer;
  Timer? _recheckTimer;
  Timer? _quietTimer;
  bool _linkDown = false;
  bool _checking = false;
  bool _started = false;
  int _recheckIndex = 0;

  /// true = çevrimdışı (kanıtlanmış). Arayüz bunu dinler.
  ValueListenable<bool> get offline => _offline;

  bool get isOffline => _offline.value;

  /// Çevrimdışından çevrimiçine her dönüşte bir olay (senkron / kuyruk boşaltma).
  Stream<void> get reconnected => _reconnected.stream;

  /// İlk kareden sonra bir kez (DI kaydı çağırır); tekrar çağrılırsa bir şey
  /// yapmaz.
  void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    final source =
        _linkDownSource ??
        Connectivity().onConnectivityChanged.map(
          (r) => r.every((c) => c == ConnectivityResult.none),
        );
    _linkSub = source.listen(_onLink, onError: _onLinkError);
  }

  /// Eklenti yoksa (test / desteklenmeyen platform) sinyal gelmez; istek
  /// sonuçları ve yoklama yine durumu belirler — sinyal hatası çevrimdışı demek
  /// değildir.
  void _onLinkError(Object error) => _linkDown = false;

  /// Bir istek sunucudan cevap aldı (4xx / 5xx dahil): internet var.
  void reportSuccess() {
    _suspectTimer?.cancel();
    _suspectTimer = null;
    _setOnline();
  }

  /// Bir istek ağ hatasıyla düştü (bağlantı kurulamadı / zaman aşımı).
  void reportFailure() => _suspect();

  void _onLink(bool down) {
    _linkDown = down;
    if (down) {
      _suspect();
    } else if (_offline.value) {
      unawaited(_check());
    } else {
      // kısa kesinti bitti: şüphe yok
      _suspectTimer?.cancel();
      _suspectTimer = null;
    }
  }

  void _suspect() {
    if (_offline.value || _suspectTimer != null) return;
    _suspectTimer = Timer(grace, () {
      _suspectTimer = null;
      if (_quietTimer != null) {
        _suspect(); // öne gelme sessizliği bitince yeniden say
        return;
      }
      unawaited(_check());
    });
  }

  Future<void> _check() async {
    if (_checking) return;
    _checking = true;
    try {
      final reachable = await _probe();
      if (reachable) {
        _setOnline();
      } else {
        _setOffline();
      }
    } finally {
      _checking = false;
    }
  }

  void _setOnline() {
    _recheckTimer?.cancel();
    _recheckTimer = null;
    _recheckIndex = 0;
    if (_offline.value) {
      _offline.value = false;
      _reconnected.add(null);
    }
  }

  void _setOffline() {
    _offline.value = true;
    _recheckTimer?.cancel();
    final wait = recheck[_recheckIndex.clamp(0, recheck.length - 1)];
    _recheckIndex++;
    _recheckTimer = Timer(wait, () => unawaited(_check()));
  }

  void _quiet() {
    _quietTimer?.cancel();
    _quietTimer = Timer(resumeGrace, () => _quietTimer = null);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _quiet();
    // geri dönüldü: çevrimdışı görünüyorsak hemen yeniden bak (belki geldi)
    if (_offline.value) unawaited(_check());
  }

  @visibleForTesting
  bool get linkDown => _linkDown;

  void dispose() {
    if (_started) WidgetsBinding.instance.removeObserver(this);
    unawaited(_linkSub?.cancel());
    _suspectTimer?.cancel();
    _recheckTimer?.cancel();
    _quietTimer?.cancel();
    unawaited(_reconnected.close());
    _offline.dispose();
  }

  /// Varsayılan yoklama: backend `/health` + bağımsız iki adres, paralel; biri
  /// cevap verirse (her durum kodu) internet var. Backend çökse bile "internet
  /// yok" denmez.
  static Future<bool> defaultProbe() async {
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 3),
        receiveTimeout: const Duration(seconds: 3),
        validateStatus: (_) => true,
      ),
    );
    final targets = [
      if (!StringConstants.useMock) '${StringConstants.baseUrl}/health',
      'https://www.gstatic.com/generate_204',
      'https://captive.apple.com/hotspot-detect.html',
    ];
    final done = Completer<bool>();
    var pending = targets.length;
    for (final url in targets) {
      unawaited(
        dio
            .head<void>(url)
            .then((_) {
              if (!done.isCompleted) done.complete(true);
            })
            .catchError((Object _) {
              if (--pending == 0 && !done.isCompleted) done.complete(false);
            }),
      );
    }
    final result = await done.future;
    dio.close(force: true);
    return result;
  }
}
