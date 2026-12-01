import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:traffic_tangle/core/integrations/integrations.dart';
import 'package:traffic_tangle/core/managers/auth_cache_manager.dart';
import 'package:traffic_tangle/core/network/interceptors/etag_interceptor.dart';
import 'package:traffic_tangle/core/network/interceptors/language_interceptor.dart';
import 'package:traffic_tangle/core/network/interceptors/mock_interceptor.dart';
import 'package:traffic_tangle/core/network/interceptors/network_status_interceptor.dart';
import 'package:traffic_tangle/core/network/interceptors/retry_interceptor.dart';
import 'package:traffic_tangle/core/network/interceptors/timing_interceptor.dart';
import 'package:traffic_tangle/core/network/network_status.dart';
import 'package:traffic_tangle/core/utils/constants/string_constants.dart';

abstract final class DioClient {
  /// Çıkışta temizlenir (SessionManager): kullanıcıya ait son gövdeler.
  static final EtagInterceptor etag = EtagInterceptor();

  static BaseOptions get _options => BaseOptions(
    baseUrl: StringConstants.baseUrl,
    // Bağlanma 10 sn (ağ yoksa erken haber), cevap 15 sn. 3 sn'den uzun iş
    // (yapay zekâ, PDF) bekletilmez: 202 + /jobs/:id (skill: long-running-jobs)
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    headers: {'Content-Type': 'application/json'},
  );

  static Dio create({
    required AuthCacheManager authCacheManager,
    NetworkStatus? networkStatus,
  }) {
    final dio = Dio(_options);

    if (StringConstants.useMock) {
      dio.interceptors.addAll([
        // ölçümü MockInterceptor kendisi kaydeder (cevabı istekte verir)
        MockInterceptor(
          scenario: StringConstants.mockScenario,
          // --dart-define=MOCK_LATENCY_MS ile gelir (varsayılan 0)
          // ignore: avoid_redundant_argument_values
          delay: StringConstants.mockLatency,
        ),
      ]);
      return dio;
    }

    dio.interceptors.addAll([
      // ilk sırada: tekrar denemeler dahil toplam süreyi ölçer
      TimingInterceptor(),
      // istek sonucu → "internet var mı?" (çevrimdışı şerit / ekran, senkron)
      NetworkStatusInterceptor(
        networkStatus ?? (NetworkStatus.instance..start()),
      ),
      LanguageInterceptor(),
      // cihaz oturumu (POST /auth/device) token'ı; 401 → yenile, bir kez tekrar
      Integrations.tokenInterceptor(_options),
      // ağ katmanı performansı (flutter-data-layer): 304 → son gövde; GET'te
      // geçici hata → sessiz yeniden deneme. Kimlik araya girenlerinden SONRA.
      etag,
      RetryInterceptor(dio),
      if (kDebugMode) LogInterceptor(requestBody: true),
    ]);
    return dio;
  }
}
