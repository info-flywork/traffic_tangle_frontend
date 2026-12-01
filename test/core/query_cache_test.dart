import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/cache/query_cache.dart';

void main() {
  late DateTime now;
  late QueryCache cache;
  setUp(() {
    now = DateTime(2026);
    cache = QueryCache(clock: () => now);
  });

  test('ikinci açılışta ağ yok; bayatlayınca tazelenir', () async {
    var calls = 0;
    Future<int> load() async => ++calls;
    expect(await cache.fetch('k', load), 1);
    expect(await cache.fetch('k', load), 1);
    now = now.add(const Duration(minutes: 6));
    expect(await cache.fetch('k', load), 2);
    expect(await cache.fetch('k', load, force: true), 3);
  });

  test('watch: önce önbellek (anında), sonra yeni değer; aynısıysa tekrar '
      'yayınlamaz', () async {
    var v = 1;
    Future<int> load() async => v;
    expect(await cache.watch('k', load).toList(), [1]);
    now = now.add(const Duration(minutes: 6));
    v = 2;
    expect(await cache.watch('k', load).toList(), [1, 2]);
    now = now.add(const Duration(minutes: 6));
    expect(await cache.watch('k', load).toList(), [2]);
  });

  test('watch: önbellek doluyken ağ hatası akışı bozmaz; boşken hata '
      'iletilir', () async {
    cache.put('k', 7);
    now = now.add(const Duration(minutes: 6));
    expect(
      await cache.watch<int>('k', () async => throw StateError('x')).toList(),
      [7],
    );
    expect(
      cache.watch<int>('yok', () async => throw StateError('x')).toList(),
      throwsStateError,
    );
  });

  test('aynı anda gelen istekler tek isteğe iner; invalidate önekle '
      'bayatlatır (veri kalır), remove siler', () async {
    var calls = 0;
    Future<int> load() async {
      calls++;
      await Future<void>.delayed(const Duration(milliseconds: 5));
      return calls;
    }

    await Future.wait([cache.fetch('a', load), cache.fetch('a', load)]);
    expect(calls, 1);
    cache
      ..put('cvs', 1)
      ..put('cvs:detail:1', 2)
      ..put('cvsx', 3)
      ..invalidate('cvs');
    expect(
      [cache.has('cvs'), cache.has('cvs:detail:1'), cache.has('cvsx')],
      [true, true, true],
      reason: 'ekrana dönüşte eski veri anında — yükleniyor yok',
    );
    expect(
      await cache.watch('cvs', () async => 10).toList(),
      [1, 10],
      reason: 'önce eski, sonra taze',
    );
    cache.remove('cvs');
    expect([cache.has('cvs'), cache.has('cvs:detail:1')], [false, false]);
  });

  test('persist: işaretli anahtar diske yazılır; yeni açılışta ilk değer '
      'diskten (anında), sonra ağ; çıkışta silinir', () async {
    final store = _MemStore();
    final first = QueryCache(clock: () => now, store: store);
    await first
        .watch('home', () async => const _Box(1), persist: _Box.fromJson)
        .toList();
    expect(store.data['home']!.json, {'n': 1});

    // uygulama yeniden açıldı: bellek boş, disk dolu
    now = now.add(const Duration(minutes: 10));
    final second = QueryCache(clock: () => now, store: store);
    expect(second.has('home'), isTrue, reason: 'BLoC yükleniyor göstermez');
    final seen = await second
        .watch('home', () async => const _Box(2), persist: _Box.fromJson)
        .toList();
    expect(seen, const [_Box(1), _Box(2)]);
    expect(store.data['home']!.json, {'n': 2});

    second.clear();
    expect(store.data, isEmpty);
  });

  test(
    'persist: işaretsiz anahtar diske yazılmaz; bozuk kayıt silinir',
    () async {
      final store = _MemStore();
      final c = QueryCache(clock: () => now, store: store);
      await c.fetch('list', () async => const _Box(1));
      expect(store.data, isEmpty);
      store.data['old'] = (json: {'x': 'eski model'}, at: now);
      final v = await c.fetch(
        'old',
        () async => const _Box(3),
        persist: _Box.fromJson,
      );
      expect(v, const _Box(3));
      expect(store.data['old']!.json, {'n': 3});
    },
  );
}

final class _MemStore implements PersistentQueryStore {
  final data = <String, ({Map<String, dynamic> json, DateTime at})>{};
  @override
  bool contains(String key) => data.containsKey(key);
  @override
  ({Map<String, dynamic> json, DateTime at})? read(String key) => data[key];
  @override
  void write(String key, Map<String, dynamic> json, DateTime at) =>
      data[key] = (json: json, at: at);
  @override
  void removeWhere(bool Function(String key) test) =>
      data.removeWhere((k, _) => test(k));
  @override
  void clear() => data.clear();
}

@immutable
final class _Box {
  const _Box(this.n);
  factory _Box.fromJson(Map<String, dynamic> j) => _Box(j['n'] as int);
  final int n;
  Map<String, dynamic> toJson() => {'n': n};
  @override
  bool operator ==(Object other) => other is _Box && other.n == n;
  @override
  int get hashCode => n.hashCode;
}
