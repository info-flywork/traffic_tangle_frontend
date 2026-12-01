import 'dart:async';

import 'package:traffic_tangle/core/auth/auth_gateway.dart';
import 'package:traffic_tangle/core/cache/query_cache.dart';
import 'package:traffic_tangle/core/network/dio_client.dart';
import 'package:traffic_tangle/core/network/network_exception.dart';
import 'package:traffic_tangle/core/network/network_manager.dart';
import 'package:traffic_tangle/core/store/user_data_store.dart'; // f2f:store
import 'package:traffic_tangle/core/utils/enum/request_type.dart';
import 'package:traffic_tangle/data/model/auth/sync_result.dart';

/// Girişten sonra / çıkışta çalışan servisler (RevenueCat, OneSignal…). Kimlik
/// = backend kullanıcı kimliği.
abstract class SessionHook {
  Future<void> onSignedIn(String backendUserId);
  Future<void> onSignedOut();
}

/// Oturumun tek sahibi: Firebase girişi → backend'e kayıt (POST /auth/sync) →
/// kancalar. Ekranlar / BLoC'lar giriş-çıkışı buradan yapar; Firebase'i
/// doğrudan çağırmaz.
class SessionManager {
  SessionManager(this._auth, this._network, {this.hooks = const []});

  final AuthGateway _auth;
  final NetworkManager _network;
  final List<SessionHook> hooks;
  String? _backendUserId;
  final _unauthorized = StreamController<String>.broadcast();

  String? get backendUserId => _backendUserId;
  AuthUser? get currentUser => _auth.currentUser;
  bool get isSignedIn => _auth.currentUser != null;

  /// Kalıcı 401 (hesap silindi / devre dışı): AuthBloc dinler ve oturumu
  /// kapatır.
  Stream<String> get unauthorized => _unauthorized.stream;
  void reportUnauthorized(String code) => _unauthorized.add(code);

  /// Uygulama açılışında: Firebase'de oturum varsa backend'le eşitle. Ağ yoksa
  /// oturum korunur.
  Future<bool> restore() async {
    if (_auth.currentUser == null) return false;
    try {
      await _sync();
    } on NetworkException catch (e) {
      if (e.statusCode == 401) {
        await signOut();
        return false;
      }
      // 503 / ağ yok: kullanıcı içeride kalır, istekler sonra yeniden dener
    }
    return true;
  }

  /// Giriş yöntemiyle oturum açar ve backend'e kaydeder (ör.
  /// `signIn(auth.signInWithGoogle)`).
  /// İptal edilirse `AuthFailure('cancelled')` fırlatır — ekran sessizce geri
  /// döner.
  Future<SyncResult> signIn(Future<AuthUser> Function() method) async {
    await method();
    try {
      return await _sync();
    } on Object {
      // Backend kaydı olmadıysa yarım oturum bırakma
      await _auth.signOut();
      rethrow;
    }
  }

  Future<SyncResult> _sync() async {
    final r = await _network.send<SyncResult>(
      path: '/auth/sync',
      method: RequestType.post,
      parserModel: SyncResult.fromJson,
    );
    if (r == null || r.userId.isEmpty) throw NetworkException.emptyResponse();
    _backendUserId = r.userId;
    for (final h in hooks) {
      try {
        await h.onSignedIn(r.userId);
      } on Object catch (_) {
        // Bir servis (ör. OneSignal) çalışmasa da giriş tamamlanır
      }
    }
    return r;
  }

  Future<void> signOut() async {
    for (final h in hooks) {
      try {
        await h.onSignedOut();
      } on Object catch (_) {}
    }
    _backendUserId = null;
    // Önceki kullanıcının verisi bir sonraki girişte görünmesin (disk dahil)
    QueryCache.instance.clear();
    await UserDataStore.clear(); // f2f:store
    DioClient.etag.clear();
    await _auth.signOut();
  }

  /// Hesabı siler: uygulamanın silme ucu (sözleşmedeki, ör. DELETE /me)
  /// çağrıldıktan SONRA bunu çağır. Backend Firebase kullanıcısını, abonelik ve
  /// bildirim kayıtlarını kendisi siler.
  Future<void> afterAccountDeleted() => signOut();
}
