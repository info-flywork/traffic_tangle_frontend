import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:traffic_tangle/core/store/app_database.dart';

/// Bir varlık türünün depoda nasıl saklanacağı. Repository'de bir kez:
/// ```dart
/// static final codec = StoreCodec<Cv>(
///   'cv', idOf: (c) => c.id, fromJson: Cv.fromJson, toJson: (c) => c.toJson(),
/// );
/// ```
final class StoreCodec<T> {
  const StoreCodec(
    this.kind, {
    required this.idOf,
    required this.fromJson,
    required this.toJson,
  });

  final String kind;
  final String Function(T item) idOf;
  final T Function(Map<String, dynamic> json) fromJson;
  final Map<String, dynamic> Function(T item) toJson;
}

/// Uygulamanın tek veri kaynağı (skill: flutter-data-layer, kural sürümü 4).
///
/// - Her varlık **kimliğine göre tek kopya** (drift `entities`); listeler
///   yalnızca sıralı kimlik tutar (`collections`). Detayda güncellenen /
///   silinen kayıt, onu gösteren her liste ve detayda **aynı karede** değişir —
///   ekranlar arası tutarsızlık olmaz, bloc'lar birbirine bağlanmaz.
/// - [watchList] / [watchOne]: depodaki veri hemen (uygulama yeniden açılsa
///   bile — disk), bayatsa ([staleAfter]) ya da hiç yoksa arkada ağdan çekilir;
///   aynı anahtara aynı anda gelen istekler tek isteğe iner. Yenilenirken ekran
///   boşalmaz; ağ hatası veri varken akışı bozmaz.
/// - Değişiklik: sunucunun döndürdüğü kayıtla [upsert], silmede [remove],
///   yeni kayıtta [addToList]; listenin sırası / filtresi değişiyorsa
///   [markStale] (veri kalır, arkada yeniden çekilir).
/// - Açık ekranların verisi uygulama öne gelince / internet dönünce
///   `SyncService` üzerinden [refreshActive] ile tazelenir.
class EntityStore {
  EntityStore(this._db, {DateTime Function()? clock})
    : _now = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;
  final _inFlight = <String, Future<void>>{};
  final _active = <String, _ActiveQuery>{};

  // ── canlı okuma + arka plan tazeleme ──

  /// Liste ekranı: önce depodaki liste, gerekirse ağdan [fetch]. Akış asla
  /// "yükleniyor" yaymaz: ilk değer gelene kadar sessiz (bloc o sırada
  /// gecikmeli iskelet gösterir); depo boş ve istek düşerse hata yayar.
  Stream<List<T>> watchList<T>(
    StoreCodec<T> codec,
    String key,
    Future<List<T>> Function() fetch, {
    Duration staleAfter = const Duration(minutes: 5),
    bool force = false,
  }) => _live<List<T>>(
    key,
    observeList(codec, key),
    () => _collectionFresh(key, staleAfter),
    () async => saveList(codec, key, await fetch()),
    force: force,
  );

  /// Detay ekranı: listede zaten gelen kayıt ANINDA görünür (aynı tür ve
  /// kimlik), tam hali arkada gelir.
  Stream<T> watchOne<T>(
    StoreCodec<T> codec,
    String id,
    Future<T> Function() fetch, {
    Duration staleAfter = const Duration(minutes: 5),
    bool force = false,
  }) => _live<T>(
    '${codec.kind}#$id',
    observeOne(codec, id),
    () => _entityFresh(codec.kind, id, staleAfter),
    () async => upsert(codec, await fetch()),
    force: force,
  );

  /// Açık (dinlenen) sorguları tazeler — `SyncService`: uygulama öne geldi /
  /// internet döndü. [all]: bayat olmasa da (çevrimdışı kalınan süre bilinmez).
  Future<void> refreshActive({bool all = false}) => Future.wait([
    for (final q in _active.values.toList())
      if (all) _refresh(q.key, q.load) else _refreshIfStale(q),
  ]);

  // ── doğrudan okuma (ağ yok) ──

  /// Depodaki liste; hiç çekilmediyse null. Liste üyelerinden herhangi biri
  /// değişince yeniden yayar (aynıysa yaymaz).
  Stream<List<T>?> observeList<T>(StoreCodec<T> codec, String key) => _db
      .customSelect(
        'SELECT e.id AS id, e.json AS json, c.ids AS ids FROM collections c '
        'LEFT JOIN entities e ON e.kind = c.kind '
        'AND e.id IN (SELECT value FROM json_each(c.ids)) '
        'WHERE c.key = ?',
        variables: [Variable.withString(key)],
        readsFrom: {_db.collections, _db.entities},
      )
      .watch()
      .map((rows) {
        if (rows.isEmpty) return null;
        final order = (jsonDecode(rows.first.read<String>('ids')) as List)
            .cast<String>();
        // LEFT JOIN: boş listede tek satır gelir, kimliği null
        final byId = <String?, String?>{
          for (final r in rows)
            r.readNullable<String>('id'): r.readNullable<String>('json'),
        };
        return [for (final id in order) ?byId[id]];
      })
      .distinct(
        (a, b) => a == null ? b == null : b != null && listEquals(a, b),
      )
      .map(
        (jsons) => jsons
            ?.map((j) => codec.fromJson(jsonDecode(j) as Map<String, dynamic>))
            .toList(),
      );

  /// Depodaki tek kayıt; yoksa null.
  Stream<T?> observeOne<T>(StoreCodec<T> codec, String id) =>
      (_db.select(_db.entities)
            ..where((e) => e.kind.equals(codec.kind) & e.id.equals(id)))
          .watchSingleOrNull()
          .map((row) => row?.json)
          .distinct()
          .map(
            (json) => json == null
                ? null
                : codec.fromJson(jsonDecode(json) as Map<String, dynamic>),
          );

  // ── yazma ──

  /// Ağdan gelen listeyi kaydet (kayıtlar + sıra) — tek işlemde.
  Future<void> saveList<T>(
    StoreCodec<T> codec,
    String key,
    List<T> items,
  ) => _db.transaction(() async {
    await _upsertRows(codec, items);
    await _db
        .into(_db.collections)
        .insertOnConflictUpdate(
          CollectionsCompanion.insert(
            key: key,
            kind: codec.kind,
            ids: jsonEncode(items.map(codec.idOf).toList()),
            fetchedAt: _now().millisecondsSinceEpoch,
          ),
        );
  });

  /// Sayfalama: sonraki sayfayı listenin sonuna ekle.
  Future<void> appendToList<T>(
    StoreCodec<T> codec,
    String key,
    List<T> items,
  ) => _db.transaction(() async {
    await _upsertRows(codec, items);
    final ids = [...await _ids(key), ...items.map(codec.idOf)];
    await _setIds(codec.kind, key, ids.toSet().toList());
  });

  /// Tek kaydı yaz (sunucunun döndürdüğü güncel hali) — onu içeren her liste
  /// ve detay güncellenir.
  Future<void> upsert<T>(StoreCodec<T> codec, T item) =>
      _upsertRows(codec, [item]);

  /// Yeni kaydı yaz ve listeye ekle (varsayılan: başa).
  Future<void> addToList<T>(
    StoreCodec<T> codec,
    String key,
    T item, {
    bool first = true,
  }) => _db.transaction(() async {
    await _upsertRows(codec, [item]);
    final id = codec.idOf(item);
    final ids = (await _ids(key))..remove(id);
    first ? ids.insert(0, id) : ids.add(id);
    await _setIds(codec.kind, key, ids);
  });

  /// Kaydı sil ve aynı türdeki bütün listelerden çıkar.
  Future<void> remove<T>(StoreCodec<T> codec, String id) =>
      _db.transaction(() async {
        await (_db.delete(
          _db.entities,
        )..where((e) => e.kind.equals(codec.kind) & e.id.equals(id))).go();
        final lists = await (_db.select(
          _db.collections,
        )..where((c) => c.kind.equals(codec.kind))).get();
        for (final c in lists) {
          final ids = (jsonDecode(c.ids) as List).cast<String>();
          if (ids.remove(id)) await _setIds(c.kind, c.key, ids);
        }
      });

  /// Liste(ler) bayat: veri ekranda kalır, dinleniyorsa hemen arkada yeniden
  /// çekilir. [key] ve `key:` ile başlayan anahtarlar.
  Future<void> markStale(String key) async {
    await (_db.update(_db.collections)
          ..where((c) => c.key.equals(key) | c.key.like('$key:%')))
        .write(const CollectionsCompanion(stale: Value(true)));
    await Future.wait([
      for (final q in _active.values.toList())
        if (q.key == key || q.key.startsWith('$key:')) _refresh(q.key, q.load),
    ]);
  }

  /// Çıkış / hesap silme: kullanıcıya ait her şey.
  Future<void> clear() => _db.clearAll();

  // ── iç ──

  Stream<V> _live<V>(
    String key,
    Stream<V?> local,
    Future<bool> Function() isFresh,
    Future<void> Function() load, {
    required bool force,
  }) {
    late final StreamController<V> out;
    StreamSubscription<V?>? sub;
    var hasValue = false;
    out = StreamController<V>(
      onListen: () {
        _active.update(
          key,
          (q) => q..listeners += 1,
          ifAbsent: () => _ActiveQuery(key, load, isFresh),
        );
        sub = local.listen((v) {
          if (v == null) return;
          hasValue = true;
          out.add(v);
        }, onError: out.addError);
        unawaited(
          (force ? Future.value(false) : isFresh()).then((fresh) async {
            if (fresh) return;
            try {
              await _refresh(key, load);
            } on Object catch (e, s) {
              // veri ekrandaysa hata akışı bozmaz (eski veri kalır)
              if (!hasValue && !out.isClosed) out.addError(e, s);
            }
          }),
        );
      },
      onCancel: () async {
        final q = _active[key];
        if (q != null && --q.listeners <= 0) _active.remove(key);
        await sub?.cancel();
      },
    );
    return out.stream;
  }

  Future<void> _refresh(String key, Future<void> Function() load) {
    final running = _inFlight[key];
    if (running != null) return running;
    // `{ … }` gövdesi şart: `=> _inFlight.remove(key)` kaldırılan Future'ı
    // (kendisini) döndürür, whenComplete onu bekler → hiç tamamlanmaz
    final future = load().whenComplete(() {
      _inFlight.remove(key)?.ignore();
    });
    return _inFlight[key] = future;
  }

  Future<void> _refreshIfStale(_ActiveQuery q) async {
    if (!await q.isFresh()) await _refresh(q.key, q.load);
  }

  Future<bool> _collectionFresh(String key, Duration staleAfter) async {
    final row = await (_db.select(
      _db.collections,
    )..where((c) => c.key.equals(key))).getSingleOrNull();
    return row != null && !row.stale && _young(row.fetchedAt, staleAfter);
  }

  Future<bool> _entityFresh(String kind, String id, Duration staleAfter) async {
    final row = await (_db.select(
      _db.entities,
    )..where((e) => e.kind.equals(kind) & e.id.equals(id))).getSingleOrNull();
    return row != null && _young(row.updatedAt, staleAfter);
  }

  bool _young(int at, Duration staleAfter) =>
      _now().millisecondsSinceEpoch - at < staleAfter.inMilliseconds;

  Future<void> _upsertRows<T>(StoreCodec<T> codec, List<T> items) async {
    final at = _now().millisecondsSinceEpoch;
    await _db.batch(
      (b) => b.insertAllOnConflictUpdate(_db.entities, [
        for (final item in items)
          EntitiesCompanion.insert(
            kind: codec.kind,
            id: codec.idOf(item),
            json: jsonEncode(codec.toJson(item)),
            updatedAt: at,
          ),
      ]),
    );
  }

  Future<List<String>> _ids(String key) async {
    final row = await (_db.select(
      _db.collections,
    )..where((c) => c.key.equals(key))).getSingleOrNull();
    return row == null ? <String>[] : (jsonDecode(row.ids) as List).cast();
  }

  Future<void> _setIds(String kind, String key, List<String> ids) => _db
      .into(_db.collections)
      .insert(
        CollectionsCompanion.insert(
          key: key,
          kind: kind,
          ids: jsonEncode(ids),
          fetchedAt: _now().millisecondsSinceEpoch,
        ),
        onConflict: DoUpdate(
          (_) => CollectionsCompanion(ids: Value(jsonEncode(ids))),
        ),
      );
}

final class _ActiveQuery {
  _ActiveQuery(this.key, this.load, this.isFresh);
  final String key;
  final Future<void> Function() load;
  final Future<bool> Function() isFresh;
  int listeners = 1;
}
