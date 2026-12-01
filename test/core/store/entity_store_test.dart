import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/store/app_database.dart';
import 'package:traffic_tangle/core/store/entity_store.dart';

final class Note {
  const Note(this.id, this.title);
  factory Note.fromJson(Map<String, dynamic> j) =>
      Note(j['id'] as String, j['title'] as String);
  final String id;
  final String title;
  Map<String, dynamic> toJson() => {'id': id, 'title': title};
  @override
  String toString() => '$id:$title';
}

final codec = StoreCodec<Note>(
  'note',
  idOf: (n) => n.id,
  fromJson: Note.fromJson,
  toJson: (n) => n.toJson(),
);

List<String> titles(List<Note> l) => [for (final n in l) n.title];

void main() {
  late AppDatabase db;
  late EntityStore store;
  var now = DateTime(2026);
  late int fetches;
  late List<Note> server;

  Future<List<Note>> fetch() async {
    fetches++;
    return List.of(server);
  }

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    now = DateTime(2026);
    store = EntityStore(db, clock: () => now);
    fetches = 0;
    server = const [Note('1', 'a'), Note('2', 'b')];
  });

  tearDown(() => db.close());

  test('iki ekran aynı listeyi ister → tek istek', () async {
    final a = store.watchList(codec, 'notes', fetch).first;
    final b = store.watchList(codec, 'notes', fetch).first;
    expect(titles(await a), ['a', 'b']);
    expect(titles(await b), ['a', 'b']);
    expect(fetches, 1);
  });

  test('taze veri: yeniden açılışta ağa gitmez; bayatsa veri hemen + '
      'arkada tazelenir', () async {
    await store.watchList(codec, 'notes', fetch).first;
    expect(fetches, 1);
    expect(titles(await store.watchList(codec, 'notes', fetch).first), [
      'a',
      'b',
    ]);
    expect(fetches, 1, reason: '5 dk dolmadı');
    now = now.add(const Duration(minutes: 6));
    server = const [Note('1', 'a'), Note('2', 'b'), Note('3', 'c')];
    final seen = await store.watchList(codec, 'notes', fetch).take(2).toList();
    expect(seen.map(titles), [
      ['a', 'b'], // önce eldeki (ekran boşalmaz)
      ['a', 'b', 'c'], // sonra taze
    ]);
    expect(fetches, 2);
  });

  test('detayda güncelleme → listede AYNI ANDA değişir', () async {
    final list = <List<String>>[];
    final sub = store
        .watchList(codec, 'notes', fetch)
        .listen((l) => list.add(titles(l)));
    await pumpEventQueue();
    final detail = await store
        .watchOne(codec, '2', () async => const Note('2', 'b'))
        .first;
    expect(detail.title, 'b', reason: 'listede gelen kayıt detayda hazır');
    await store.upsert(codec, const Note('2', 'B (düzenlendi)'));
    await pumpEventQueue();
    expect(list.last, ['a', 'B (düzenlendi)']);
    await sub.cancel();
  });

  test(
    'silinen kayıt bütün listelerden düşer; yeni kayıt başa eklenir',
    () async {
      final all = <List<String>>[];
      final fav = <List<String>>[];
      await store.saveList(codec, 'notes', server);
      await store.saveList(codec, 'notes:fav', const [Note('2', 'b')]);
      final s1 = store
          .observeList(codec, 'notes')
          .listen((l) => all.add(titles(l!)));
      final s2 = store
          .observeList(codec, 'notes:fav')
          .listen((l) => fav.add(titles(l!)));
      await pumpEventQueue();
      await store.remove(codec, '2');
      await store.addToList(codec, 'notes', const Note('9', 'yeni'));
      await pumpEventQueue();
      expect(all.last, ['yeni', 'a']);
      expect(fav.last, isEmpty);
      await s1.cancel();
      await s2.cancel();
    },
  );

  test('ağ hatası: veri varsa ekranda kalır; hiç veri yoksa hata', () async {
    Future<List<Note>> broken() async => throw Exception('ağ yok');
    await expectLater(
      store.watchList(codec, 'x', broken),
      emitsError(isA<Exception>()),
    );
    await store.saveList(codec, 'notes', server);
    now = now.add(const Duration(minutes: 6));
    final events = <Object>[];
    final sub = store
        .watchList(codec, 'notes', broken)
        .listen(events.add, onError: events.add);
    await pumpEventQueue();
    expect(events, hasLength(1));
    expect(titles(events.single as List<Note>), ['a', 'b']);
    await sub.cancel();
  });

  test(
    'markStale: dinlenen liste veri silinmeden arkada yeniden çekilir',
    () async {
      final seen = <List<String>>[];
      final sub = store
          .watchList(codec, 'notes', fetch)
          .listen((l) => seen.add(titles(l)));
      await pumpEventQueue();
      server = const [Note('2', 'b'), Note('1', 'a')];
      await store.markStale('notes');
      await pumpEventQueue();
      expect(seen, [
        ['a', 'b'],
        ['b', 'a'],
      ]);
      expect(fetches, 2);
      await sub.cancel();
    },
  );

  test(
    'refreshActive(all): yalnızca açık ekranların sorguları tazelenir',
    () async {
      final sub = store.watchList(codec, 'notes', fetch).listen((_) {});
      await pumpEventQueue();
      await store.watchList(codec, 'other', fetch).first; // kapandı
      expect(fetches, 2);
      await store.refreshActive(all: true);
      expect(fetches, 3, reason: 'yalnızca açık olan');
      await sub.cancel();
    },
  );

  test('uygulama yeniden açılır: veri diskten, ağsız', () async {
    final shared = DatabaseConnection(NativeDatabase.memory());
    final db1 = AppDatabase(shared);
    await EntityStore(db1, clock: () => now).saveList(codec, 'notes', server);
    final again = EntityStore(AppDatabase(shared), clock: () => now);
    expect(titles(await again.watchList(codec, 'notes', fetch).first), [
      'a',
      'b',
    ]);
    expect(fetches, 0);
    await db1.close();
  });
}
