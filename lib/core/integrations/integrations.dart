import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:traffic_tangle/core/auth/auth_gateway.dart';
import 'package:traffic_tangle/core/auth/device_auth_gateway.dart';
import 'package:traffic_tangle/core/auth/mock_auth_gateway.dart';
import 'package:traffic_tangle/core/network/interceptors/firebase_token_interceptor.dart';
import 'package:traffic_tangle/core/network/network_manager.dart';
import 'package:traffic_tangle/core/notifications/local_notification_service.dart';
import 'package:traffic_tangle/core/purchases/purchase_service.dart';
import 'package:traffic_tangle/core/purchases/revenuecat_purchase_service.dart';
import 'package:traffic_tangle/core/push/push_service.dart';
import 'package:traffic_tangle/core/session/session_manager.dart';
import 'package:traffic_tangle/core/utils/constants/string_constants.dart';

/// Dış servislerin tek giriş noktası — CİHAZ GİRİŞİ (oyunlar): Firebase ve
/// OneSignal yok. Giriş `DeviceAuthGateway` (backend `/auth/device`), push
/// yalnızca yerel bildirim.
/// - `initialize()` → `main()`'de, `runApp`'tan önce (kayıtlı oturumu okur)
/// - `register(getIt, useMock:)` → `configureDependencies()` içinde,
///   Network'ten sonra. Mock modunda (testler, golden, önizleme) hiçbir dış
///   servis başlatılmaz.
abstract final class Integrations {
  /// İlk kareden ÖNCE yalnızca zorunlu olan: kayıtlı cihaz oturumu (oturum
  /// kontrolü ona bağlı; ağ isteği yok).
  static Future<void> initialize({required bool useMock}) async {
    if (useMock) return;
    await DeviceAuthGateway.preload();
  }

  /// İlk kareden SONRA, paralel: RevenueCat ve yerel bildirimler açılışı
  /// bekletmez. `main`'de, `runApp`'ten sonra:
  /// ```dart
  /// WidgetsBinding.instance.addPostFrameCallback(
  ///   (_) => Integrations.initializeDeferred(useMock: …),
  /// );
  /// ```
  static Future<void> initializeDeferred({required bool useMock}) async {
    if (useMock) return;
    final getIt = GetIt.instance;
    await Future.wait(
      [
        getIt<PurchaseService>().configure(),
        getIt<LocalNotificationService>().initialize(),
      ].map(
        (f) => f.catchError((Object e) => debugPrint('ertelenmiş kurulum: $e')),
      ),
    );
  }

  static void register(
    GetIt getIt, {
    required bool useMock,
    // Firebase'li sürümle aynı imza (çağıran kod değişmesin); cihaz girişinde
    // sunucu push'u yok
    // ignore: avoid_unused_parameters
    bool push = false,
    bool purchases = true,
  }) {
    getIt
      ..registerLazySingleton<AuthGateway>(
        () => useMock
            ? MockAuthGateway()
            // Token interceptor'ı olmayan ayrı istemci: yenileme kendini
            // çağırmasın
            : DeviceAuthGateway(
                Dio(
                  BaseOptions(
                    baseUrl: StringConstants.baseUrl,
                    connectTimeout: const Duration(seconds: 15),
                    receiveTimeout: const Duration(seconds: 15),
                  ),
                ),
              ),
      )
      ..registerLazySingleton<PurchaseService>(
        () => useMock || !purchases
            ? MockPurchaseService()
            : RevenueCatPurchaseService(getIt<NetworkManager>()),
      )
      ..registerLazySingleton<PushService>(NoopPushService.new)
      ..registerLazySingleton<LocalNotificationService>(
        () => useMock
            ? FakeLocalNotificationService()
            : FlutterLocalNotificationService(),
      )
      ..registerLazySingleton<SessionManager>(
        () => SessionManager(
          getIt<AuthGateway>(),
          getIt<NetworkManager>(),
          hooks: [getIt<PurchaseService>()],
        ),
      );
  }

  /// Gerçek API modunda Dio'ya token interceptor'ı (DioClient.create içinde,
  /// mock değilken). 401 → token yenilenir, istek bir kez tekrarlanır.
  static Interceptor tokenInterceptor(BaseOptions options) =>
      FirebaseTokenInterceptor(
        GetIt.instance<AuthGateway>(),
        Dio(options),
        onUnauthorized: (code) =>
            GetIt.instance<SessionManager>().reportUnauthorized(code),
      );
}
