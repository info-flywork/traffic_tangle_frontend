import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';
import 'package:traffic_tangle/core/network/network_exception.dart';
import 'package:traffic_tangle/core/network/network_manager.dart';
import 'package:traffic_tangle/core/network/network_status.dart';
import 'package:traffic_tangle/core/store/app_database.dart';
import 'package:traffic_tangle/core/store/entity_store.dart';
import 'package:traffic_tangle/core/utils/enum/request_type.dart';

/// Kalıcı olarak reddedilen değişiklik (ör. 422, 403) — ekranda gösterilecek.
@immutable
class MutationFailure {
  const MutationFailure(this.method, this.path, this.message);
  final String method;
  final String path;
  final String message;
}

/// Değişiklikler önce ekranda, sonra sunucuda (skill: flutter-data-layer).
///
/// Repository değişikliği önce depoya yazar (iyimser: `EntityStore.upsert /
/// remove`), sonra [send] ile kuyruğa verir. Kuyruk:
/// - isteği hemen göndermeyi dener (çevrimiçiyse kullanıcı fark etmez);
/// - internet yoksa / sunucu geçici hata verdiyse isteği **diskte** bekletir
///   (uygulama kapansa da kaybolmaz), ekrandaki değişiklik kalır; internet
///   dönünce, uygulama açılınca / öne gelince SIRAYLA gönderir;
/// - her istek kendi `Idempotency-Key`'iyle gider — tekrar göndermek çift kayıt
///   yapmaz (backend ikinci kopyayı işlemez);
/// - kalıcı ret (4xx): istek düşer, [staleKeys] bayatlatılır (sunucudaki doğru
///   hal ekrana gelir) ve [failures] yayar (ekran "kaydedilemedi" der).
///
/// Kuyruğa VERİLMEYECEKLER (doğrudan `NetworkManager`, çevrimdışıysa hata):
/// ödeme / satın alma, giriş / çıkış, hesap silme, sunucunun vereceği kimliğe
/// hemen ihtiyaç duyan oluşturma.
class MutationQueue with WidgetsBindingObserver {
  MutationQueue(
    this._db,
    this._network,
    this._store,
    this._status, {
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final AppDatabase _db;
  final NetworkManager _network;
  final EntityStore _store;
  final NetworkStatus _status;
  final DateTime Function() _now;
  final _failures = StreamController<MutationFailure>.broadcast();
  StreamSubscription<void>? _sub;
  Future<void>? _flushing;
  bool _started = false;

  /// Kalıcı olarak reddedilen değişiklikler (snackbar).
  Stream<MutationFailure> get failures => _failures.stream;

  /// Gönderilmeyi bekleyen değişiklik sayısı (ör. "2 değişiklik bekliyor").
  Stream<int> watchPending() => _db.outbox.count().watchSingle().distinct();

  /// İnternet dönünce / öne gelince kuyruğu boşaltır; açılışta bir kez dener.
  void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _sub = _status.reconnected.listen((_) => unawaited(flush()));
    unawaited(flush());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(flush());
  }

  /// Değişikliği kuyruğa al ve hemen göndermeyi dene.
  ///
  /// [onDone]: istek bu oturumda başarılı olursa sunucunun döndürdüğü `data`
  /// ile (ör. `_store.upsert(codec, Cv.fromJson(data))`). Uygulama yeniden
  /// açıldıktan sonra gönderilirse çağrılamaz — o durumda [staleKeys]
  /// bayatlatılır, veri sunucudan yeniden gelir.
  /// Kalıcı ret bu çağrıda olursa [NetworkException] fırlatır (bloc geri alır).
  Future<void> send({
    required RequestType method,
    required String path,
    Map<String, dynamic>? body,
    List<String> staleKeys = const [],
    Future<void> Function(Object? data)? onDone,
  }) async {
    final id = await _db
        .into(_db.outbox)
        .insert(
          OutboxCompanion.insert(
            idemKey: NetworkManager.newIdempotencyKey(),
            method: method.value,
            path: path,
            body: Value(body == null ? null : jsonEncode(body)),
            staleKeys: Value(jsonEncode(staleKeys)),
            createdAt: _now().millisecondsSinceEpoch,
          ),
        );
    _waiting.add(id);
    try {
      // Sıra korunur: önce bekleyenler gider; bu istek onların ardından
      await flush();
    } finally {
      // Bu çağrı içinde gönderilemediyse artık bekleyen sıradan bir iştir:
      // sonra gönderildiğinde staleKeys bayatlatılır (onDone çağrılamaz)
      _waiting.remove(id);
    }
    if (!_outcomes.containsKey(id)) return; // bekliyor (çevrimdışı / geçici)
    final outcome = _outcomes.remove(id);
    if (outcome is NetworkException) throw outcome;
    await onDone?.call(outcome);
  }

  // send() içinde sonucu beklenen işler ve sonuçları (onDone / hata için)
  final _waiting = <int>{};
  final _outcomes = <int, Object?>{};

  /// Bekleyenleri sırayla gönderir; geçici hatada durur (sıra bozulmaz).
  Future<void> flush() => _flushing ??= _flush().whenComplete(() {
    _flushing = null;
  });

  /// Gönderim kapısı: false iken kuyruk bekler (ör. cihaz girişi henüz
  /// tamamlanmadı — kimliksiz istek 401 alıp kalıcı ret sayılmasın).
  bool Function()? canSend;

  Future<void> _flush() async {
    if (!(canSend?.call() ?? true)) return;
    while (true) {
      final next =
          await (_db.select(_db.outbox)
                ..orderBy([(o) => OrderingTerm.asc(o.id)])
                ..limit(1))
              .getSingleOrNull();
      if (next == null) return;
      try {
        final data = await _network.sendRaw(
          path: next.path,
          method: RequestType.values.firstWhere(
            (m) => m.value == next.method,
          ),
          data: next.body == null
              ? null
              : jsonDecode(next.body!) as Map<String, dynamic>,
          idempotencyKey: next.idemKey,
        );
        await _finish(next, data);
      } on NetworkException catch (e) {
        if (_transient(e)) {
          await (_db.update(_db.outbox)..where((o) => o.id.equals(next.id)))
              .write(OutboxCompanion(attempts: Value(next.attempts + 1)));
          return; // internet dönünce / öne gelince yeniden
        }
        await _finish(next, e);
        _failures.add(MutationFailure(next.method, next.path, e.message));
      }
    }
  }

  Future<void> _finish(OutboxRow row, Object? outcome) async {
    await (_db.delete(_db.outbox)..where((o) => o.id.equals(row.id))).go();
    final awaited = _waiting.contains(row.id);
    if (awaited) _outcomes[row.id] = outcome;
    // Sonucu send() işlemeyecekse (beklemeden sonra gönderildi) ya da iş
    // reddedildiyse: sunucudaki doğru hal ekrana gelsin
    if (outcome is NetworkException || !awaited) {
      for (final key in (jsonDecode(row.staleKeys) as List).cast<String>()) {
        await _store.markStale(key);
      }
    }
  }

  static bool _transient(NetworkException e) {
    if (e is RequestCancelledException) return true;
    final code = e.statusCode;
    return code == null || code >= 500 || code == 408 || code == 429;
  }

  void dispose() {
    if (_started) WidgetsBinding.instance.removeObserver(this);
    unawaited(_sub?.cancel());
    unawaited(_failures.close());
  }
}
