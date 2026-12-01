import 'package:flutter/foundation.dart';

abstract final class StringConstants {
  /// Gizlilik ve destek sayfası (mağaza gereği).
  static const String privacyUrl = String.fromEnvironment(
    'PRIVACY_URL',
    defaultValue: 'https://example.com/privacy',
  );

  /// API adresi. `--dart-define=BASE_URL=…` verilirse o; verilmezse debug
  /// (simülatör / emülatör) bu bilgisayardaki backend'e, release (mağaza)
  /// canlı adrese gider — canlıya geçerken değiştirmek gerekmez.
  /// Gerçek cihazda debug: `--dart-define=BASE_URL=http://<ip>:3101`.
  static String get baseUrl {
    const override = String.fromEnvironment('BASE_URL');
    if (override.isNotEmpty) return override;
    if (kReleaseMode) return liveBaseUrl;
    // Android emülatöründe bilgisayar 10.0.2.2'dir
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return android ? 'http://10.0.2.2:$devPort' : 'http://localhost:$devPort';
  }

  /// Canlı API adresi (release derlemeler)
  static const String liveBaseUrl = 'https://traffictangle.fly-work.com';

  /// Yerel backend portu (debug derlemeler)
  static const int devPort = 3101;

  /// Front-end modu: true iken tüm istekler `MockInterceptor` tarafından
  /// `assets/mock/` altındaki JSON dosyalarından cevaplanır.
  /// Backend bağlandığında `--dart-define=USE_MOCK=false` ile kapatılır.
  static const bool useMock = bool.fromEnvironment('USE_MOCK');

  /// Mock senaryosu: `default`, `empty` veya `error`.
  static const String mockScenario = String.fromEnvironment(
    'MOCK_SCENARIO',
    defaultValue: 'default',
  );

  /// Mock cevaplarına eklenen yapay ağ gecikmesi (ms). Uygulamada 0 — kullanıcı
  /// sahte bekleme görmez (kullanıcı kararı 2026-10-21); yalnızca yükleniyor
  /// durumlarını sınayan testler `--dart-define=MOCK_LATENCY_MS=400` verir.
  // Derleme anında 0 görünür; değer --dart-define ile gelir.
  // ignore: use_named_constants
  static const Duration mockLatency = Duration(
    // ignore: avoid_redundant_argument_values
    milliseconds: int.fromEnvironment('MOCK_LATENCY_MS'),
  );
}
