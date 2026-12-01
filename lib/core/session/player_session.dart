import 'dart:async';

import 'package:traffic_tangle/core/auth/auth_gateway.dart';
import 'package:traffic_tangle/core/network/network_status.dart';
import 'package:traffic_tangle/core/session/session_manager.dart';
import 'package:traffic_tangle/core/store/mutation_queue.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';

/// Cihaz oturumu (oyun): kullanıcıya hiçbir şey sorulmaz. Splash [start]'ı
/// beklemeden çağırır; oyun ağ / giriş olmadan da açılır ve oynanır
/// (yerel-önce). Oturum açılınca bekleyen değişiklikler gönderilir ve ilerleme
/// sunucudan (yetkili) tazelenir.
class PlayerSession {
  PlayerSession(
    this._session,
    this._auth,
    this._progress,
    this._queue,
    this._status,
  ) {
    // Kimliksiz istek gönderilmesin: ilk açılışta çevrimdışı oynanan bölümler
    // giriş yapılınca sırayla gider
    _queue.canSend = () => _session.isSignedIn;
  }

  final SessionManager _session;
  final AuthGateway _auth;
  final ProgressRepository _progress;
  final MutationQueue _queue;
  final NetworkStatus _status;

  Future<void>? _starting;
  StreamSubscription<void>? _reconnectSub;
  StreamSubscription<String>? _unauthorizedSub;

  /// Açılışta bir kez (tekrar çağrı aynı işi bekler).
  Future<void> start() => _starting ??= _start();

  Future<void> _start() async {
    _unauthorizedSub ??= _session.unauthorized.listen(
      (_) => unawaited(_reconnect(fresh: true)),
    );
    _reconnectSub ??= _status.reconnected.listen(
      (_) => unawaited(_reconnect()),
    );
    await _reconnect();
  }

  Future<void>? _connecting;

  /// Oturum yoksa sessizce açar, sonra kuyruğu boşaltır ve ilerlemeyi
  /// eşitler. Ağ yoksa sessizce vazgeçer (internet dönünce yeniden).
  Future<void> _reconnect({bool fresh = false}) =>
      _connecting ??= _connect(fresh: fresh).whenComplete(
        () => _connecting = null,
      );

  Future<void> _connect({required bool fresh}) async {
    try {
      if (fresh) {
        // Kalıcı 401 (token iptal / hesap silindi): cihaz yeniden girer;
        // aynı cihaz aynı hesabı, silinmişse yeni hesabı alır
        await _session.signOut();
      }
      // Bu açılışta backend'le eşitlendiyse yeniden giriş yok
      if (fresh || _session.backendUserId == null) {
        final restored = !fresh && await _session.restore();
        if (!restored) await _session.signIn(_auth.signInAnonymously);
      }
    } on Object {
      return; // ağ yok / sunucu hatası: oyun yerelde sürer
    }
    await _queue.flush();
    await _progress.syncFromServer();
  }

  void dispose() {
    unawaited(_reconnectSub?.cancel());
    unawaited(_unauthorizedSub?.cancel());
  }
}
