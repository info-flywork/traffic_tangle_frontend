import 'dart:async';

import 'package:traffic_tangle/core/session/session_manager.dart';

/// Sunucudan gelen push — CİHAZ GİRİŞİ (oyunlar): OneSignal yok, yalnızca
/// yerel bildirimler (LocalNotificationService). Arayüz Firebase'li sürümle
/// aynı ki ekran kodu değişmesin.
abstract class PushService implements SessionHook {
  Future<void> initialize();

  /// İzin iste — açılışta değil, kullanıcıya anlamlı bir anda.
  Future<bool> requestPermission();
  bool get hasPermission;
  Stream<String> get openedRoutes;
}

/// Hiçbir şey yapmaz (sunucu push'u yok).
class NoopPushService implements PushService {
  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  bool get hasPermission => false;

  @override
  Stream<String> get openedRoutes => const Stream.empty();

  @override
  Future<void> onSignedIn(String backendUserId) async {}

  @override
  Future<void> onSignedOut() async {}
}
