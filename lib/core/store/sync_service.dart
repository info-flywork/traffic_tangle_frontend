import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:traffic_tangle/core/network/network_status.dart';
import 'package:traffic_tangle/core/store/entity_store.dart';

/// Açık ekranların verisini kendiliğinden tazeler (skill: flutter-data-layer):
/// - internet geri gelince: dinlenen BÜTÜN sorgular (çevrimdışı kalınan süre
///   bilinmez);
/// - uygulama öne gelince: yalnızca bayat olanlar, en sık [minGap]'te bir
///   (hızlı arka plan / ön plan geçişleri istek yağmuru yapmaz).
/// Ekranlar bunun için bir şey yapmaz; `EntityStore.watchList / watchOne`
/// kullanmaları yeter.
class SyncService with WidgetsBindingObserver {
  SyncService(
    this._store,
    this._status, {
    this.minGap = const Duration(seconds: 30),
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  /// DI kaydı: tazeleyiciyi başlatır, depoyu aynen döner
  /// (`registerLazySingleton` içinde, integrate yazar).
  static EntityStore attach(EntityStore store, NetworkStatus status) {
    SyncService(store, status).start();
    return store;
  }

  final EntityStore _store;
  final NetworkStatus _status;
  final Duration minGap;
  final DateTime Function() _now;
  StreamSubscription<void>? _sub;
  DateTime? _last;
  bool _started = false;

  void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _last = _now();
    _sub = _status.reconnected.listen((_) => unawaited(_run(all: true)));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final last = _last;
    if (last != null && _now().difference(last) < minGap) return;
    unawaited(_run(all: false));
  }

  Future<void> _run({required bool all}) async {
    _last = _now();
    try {
      await _store.refreshActive(all: all);
    } on Object {
      // tazeleme hatası ekrandaki veriyi bozmaz; sonraki fırsatta tekrar
    }
  }

  void dispose() {
    if (_started) WidgetsBinding.instance.removeObserver(this);
    unawaited(_sub?.cancel());
  }
}
