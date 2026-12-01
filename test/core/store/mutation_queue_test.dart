import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/network/network_exception.dart';
import 'package:traffic_tangle/core/network/network_manager.dart';
import 'package:traffic_tangle/core/network/network_status.dart';
import 'package:traffic_tangle/core/store/app_database.dart';
import 'package:traffic_tangle/core/store/entity_store.dart';
import 'package:traffic_tangle/core/store/mutation_queue.dart';
import 'package:traffic_tangle/core/utils/enum/request_type.dart';

/// Sahte sunucu: `mode` = 'ok' | 'offline' | 'reject' | '503'.
class _Server implements HttpClientAdapter {
  String mode = 'ok';
  final seen = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (mode == 'offline') {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'no internet',
      );
    }
    seen.add(options);
    final (status, body) = switch (mode) {
      'reject' => (422, {'status': 'error', 'message': 'geçersiz'}),
      '503' => (503, {'status': 'error', 'message': 'meşgul'}),
      _ => (
        200,
        {
          'status': 'success',
          'data': {'id': '1', 'title': 'sunucu'},
        },
      ),
    };
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

final class Note {
  const Note(this.id, this.title);
  factory Note.fromJson(Map<String, dynamic> j) =>
      Note(j['id'] as String, j['title'] as String);
  final String id;
  final String title;
}

final codec = StoreCodec<Note>(
  'note',
  idOf: (n) => n.id,
  fromJson: Note.fromJson,
  toJson: (n) => {'id': n.id, 'title': n.title},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DatabaseConnection conn;
  late AppDatabase db;
  late EntityStore store;
  late _Server server;
  late NetworkManager network;
  late NetworkStatus status;
  late MutationQueue queue;
  late int fetches;

  MutationQueue newQueue(AppDatabase d) =>
      MutationQueue(d, network, EntityStore(d), status);

  setUp(() async {
    conn = DatabaseConnection(NativeDatabase.memory());
    db = AppDatabase(conn);
    store = EntityStore(db);
    server = _Server();
    network = NetworkManager(Dio()..httpClientAdapter = server);
    status = NetworkStatus(
      linkDown: const Stream.empty(),
      probe: () async => false,
      grace: const Duration(milliseconds: 1),
      resumeGrace: Duration.zero,
    );
    queue = MutationQueue(db, network, store, status);
    fetches = 0;
    await store.saveList(codec, 'notes', const [Note('1', 'eski')]);
  });

  tearDown(() async {
    queue.dispose();
    status.dispose();
    await db.close();
  });

  Future<void> rename(String title, {MutationQueue? q}) async {
    // iyimser: önce ekranda
    await store.upsert(codec, Note('1', title));
    await (q ?? queue).send(
      method: RequestType.patch,
      path: '/notes/1',
      body: {'title': title},
      staleKeys: ['notes'],
      onDone: (data) =>
          store.upsert(codec, Note.fromJson(data! as Map<String, dynamic>)),
    );
  }

  Future<List<String>> titles() async => [
    for (final n in (await store.observeList(codec, 'notes').first)!) n.title,
  ];

  test(
    'çevrimiçi: hemen gider, sunucunun kaydı depoya yazılır, kuyruk boş',
    () async {
      await rename('yeni');
      expect(server.seen.single.headers['Idempotency-Key'], isA<String>());
      expect(await titles(), ['sunucu']);
      expect(await queue.watchPending().first, 0);
    },
  );

  test('çevrimdışı: ekrandaki değişiklik kalır, istek diskte bekler; '
      'internet gelince AYNI anahtarla gider', () async {
    server.mode = 'offline';
    await rename('çevrimdışı düzenleme');
    expect(await titles(), ['çevrimdışı düzenleme'], reason: 'iyimser kalır');
    expect(await queue.watchPending().first, 1);
    final key = (await db.select(db.outbox).getSingle()).idemKey;
    server.mode = 'ok';
    // bayatlatılan liste dinleniyorsa yeniden çekilir
    final sub = store
        .watchList(codec, 'notes', () async {
          fetches++;
          return const [Note('1', 'sunucu')];
        })
        .listen((_) {});
    await pumpEventQueue();
    await queue.flush();
    await pumpEventQueue();
    expect(server.seen.single.headers['Idempotency-Key'], key);
    expect(await queue.watchPending().first, 0);
    expect(fetches, greaterThan(0), reason: 'sunucudaki doğru hal geldi');
    await sub.cancel();
  });

  test(
    'kalıcı ret (422): istek düşer, hata yayılır, send hata fırlatır',
    () async {
      server.mode = 'reject';
      final failures = <MutationFailure>[];
      final sub = queue.failures.listen(failures.add);
      await expectLater(rename('geçersiz'), throwsA(isA<NetworkException>()));
      await pumpEventQueue();
      expect(failures.single.message, 'geçersiz');
      expect(await queue.watchPending().first, 0);
      await sub.cancel();
    },
  );

  test(
    'sıra korunur: öndeki geçici hatada sonrakiler beklemez gitmez',
    () async {
      server.mode = '503';
      await queue.send(method: RequestType.patch, path: '/a');
      await queue.send(method: RequestType.patch, path: '/b');
      expect(
        server.seen.map((o) => o.path),
        isNot(contains('/b')),
        reason: '/b, /a gitmeden gitmez',
      );
      expect(await queue.watchPending().first, 2);
      server.mode = 'ok';
      server.seen.clear();
      await queue.flush();
      expect(server.seen.map((o) => o.path), ['/a', '/b']);
      expect(await queue.watchPending().first, 0);
    },
  );

  test(
    'uygulama kapanıp açılır: bekleyen değişiklik kaybolmaz, gönderilir',
    () async {
      server.mode = 'offline';
      await rename('kapanmadan önce');
      queue.dispose();
      final reopened = newQueue(AppDatabase(conn));
      server.mode = 'ok';
      await reopened.flush();
      expect(server.seen.single.path, '/notes/1');
      expect(await reopened.watchPending().first, 0);
      reopened.dispose();
    },
  );

  test('internet dönünce kuyruk kendiliğinden boşalır', () async {
    server.mode = 'offline';
    queue.start();
    status.start();
    await rename('bekleyen');
    status.reportFailure();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(status.isOffline, isTrue);
    server.mode = 'ok';
    status.reportSuccess(); // bir istek cevap aldı → yeniden bağlandı
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(server.seen, hasLength(1));
    expect(await queue.watchPending().first, 0);
  });
}
