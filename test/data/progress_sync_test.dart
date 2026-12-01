import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traffic_tangle/core/managers/shared_pref_manager.dart';
import 'package:traffic_tangle/core/network/network_manager.dart';
import 'package:traffic_tangle/core/network/network_status.dart';
import 'package:traffic_tangle/core/store/app_database.dart';
import 'package:traffic_tangle/core/store/entity_store.dart';
import 'package:traffic_tangle/core/store/mutation_queue.dart';
import 'package:traffic_tangle/data/model/progress/booster_type.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';
import 'package:traffic_tangle/data/repository/level_repository.dart';
import 'package:traffic_tangle/data/repository/progress_remote.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';

Map<String, dynamic> _progress({int coins = 300, int stars = 0}) =>
    PlayerProgress(coins: coins, stars: stars).toJson();

/// Sahte backend: yol → cevap; `offline` iken bağlantı hatası.
class _Server implements HttpClientAdapter {
  bool offline = false;
  final seen = <RequestOptions>[];
  final routes = <String, (int, Map<String, dynamic>)>{};

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (offline) {
      throw DioException.connectionError(requestOptions: o, reason: 'yok');
    }
    seen.add(o);
    final (status, data) =
        routes['${o.method} ${o.path}'] ??
        (404, {'status': 'error', 'message': 'yok'});
    return ResponseBody.fromString(
      jsonEncode(data),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late _Server server;
  late NetworkStatus status;
  late MutationQueue queue;
  late ProgressRepository repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SharedPrefManager.instance.init();
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    server = _Server();
    final network = NetworkManager(Dio()..httpClientAdapter = server);
    status = NetworkStatus(
      linkDown: const Stream.empty(),
      probe: () async => false,
      grace: const Duration(milliseconds: 1),
      resumeGrace: Duration.zero,
    );
    queue = MutationQueue(db, network, EntityStore(db), status);
    repo = ProgressRepository(
      SharedPrefManager.instance,
      LevelRepository(loadAsset: (p) => File(p).readAsString()),
      ApiProgressRemote(network, queue),
    );
  });

  tearDown(() async {
    queue.dispose();
    status.dispose();
    await db.close();
  });

  Future<void> settle() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  test('ipucu: yerelde hemen düşer, sunucuya gider, sunucunun bakiyesi '
      'yazılır', () async {
    server.routes['POST /wallet/spend'] = (
      200,
      {
        'status': 'success',
        'data': {'spent': 100, 'progress': _progress(coins: 180)},
      },
    );
    expect(
      await repo.spendCoins(100, SpendReason.hint, levelNumber: 12),
      isTrue,
    );
    expect(repo.current.coins, 200); // iyimser
    await settle();
    final req = server.seen.single;
    expect(req.path, '/wallet/spend');
    expect(req.data, {'reason': 'hint', 'level_number': 12});
    expect(req.headers['Idempotency-Key'], isNotNull);
    expect(repo.current.coins, 180); // sunucu yetkili
  });

  test('bölüm bitişi: süre ve hamle gönderilir', () async {
    server.routes['POST /levels/3/complete'] = (
      200,
      {
        'status': 'success',
        'data': {'progress': _progress(coins: 350, stars: 1)},
      },
    );
    await repo.completeLevel(3, movesUsed: 7, durationMs: 41000);
    await settle();
    expect(server.seen.single.data, {'moves_used': 7, 'duration_ms': 41000});
    expect(repo.current.stars, 1);
  });

  test('çevrimdışı: oyun sürer, değişiklik kuyrukta bekler; internet '
      'dönünce gider ve ilerleme tazelenir', () async {
    server.offline = true;
    await repo.useBooster(BoosterType.freezeTime, levelNumber: 4);
    await settle();
    expect(repo.current.freezeTimeCount, 1);
    expect(await queue.watchPending().first, 1);

    server
      ..offline = false
      ..routes['POST /boosters/freeze_time/use'] = (
        200,
        {
          'status': 'success',
          'data': {'progress': _progress()},
        },
      )
      ..routes['GET /me/progress'] = (
        200,
        {'status': 'success', 'data': _progress(coins: 999)},
      );
    await queue.flush();
    await settle();
    expect(server.seen.map((r) => '${r.method} ${r.path}'), [
      'POST /boosters/freeze_time/use',
      'GET /me/progress',
    ]);
    expect(repo.current.coins, 999);
  });

  test('kalıcı ret (yetersiz coin): sunucudaki doğru hal gelir', () async {
    server
      ..routes['POST /wallet/spend'] = (
        409,
        {'status': 'error', 'code': 'INSUFFICIENT_COINS', 'message': 'x'},
      )
      ..routes['GET /me/progress'] = (
        200,
        {'status': 'success', 'data': _progress(coins: 50)},
      );
    await repo.spendCoins(150, SpendReason.colorBox, levelNumber: 2);
    await settle();
    expect(repo.current.coins, 50);
  });

  test('açılış eşitlemesi: bootstrap ilerlemesi yerel kayda yazılır', () async {
    server.routes['GET /me/bootstrap'] = (
      200,
      {
        'status': 'success',
        'data': {
          'progress': _progress(coins: 720, stars: 4),
          'next_building': null,
          'premium': false,
          'server_time': '2026-11-26T09:00:00.000Z',
        },
      },
    );
    await repo.syncFromServer();
    expect(repo.current.coins, 720);
    expect(repo.current.stars, 4);
  });

  test('açılışta ağ yoksa yerel kayıtla devam (hata yok)', () async {
    server.offline = true;
    await repo.syncFromServer();
    expect(repo.current, const PlayerProgress());
  });
}
