import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Sunucudan gelen varlıklar — tür + kimlik başına TEK kopya. Aynı kayıt
/// (ör. bir CV) hem listede hem detayda bu satırdan okunur; güncellenince
/// onu gösteren her ekran aynı anda güncellenir.
@DataClassName('EntityRow')
class Entities extends Table {
  TextColumn get kind => text()();
  TextColumn get id => text()();
  TextColumn get json => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {kind, id};
}

/// Listeler: anahtar → sıralı kimlikler (`ids` JSON dizi) + ne zaman çekildiği.
/// `stale`: değişiklik sonrası "yeniden çek" işareti (veri ekranda kalır).
@DataClassName('CollectionRow')
class Collections extends Table {
  TextColumn get key => text()();
  TextColumn get kind => text()();
  TextColumn get ids => text()();
  IntColumn get fetchedAt => integer()();
  BoolColumn get stale => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Gönderilmeyi bekleyen değişiklikler (çevrimdışı kuyruk — `MutationQueue`).
/// Kullanıcının yaptığı iştir: uygulama kapansa da kaybolmaz, şema
/// yükseltmesinde SİLİNMEZ. `idemKey` her yeniden gönderimde aynı → backend
/// ikinci kopyayı işlemez.
@DataClassName('OutboxRow')
class Outbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get idemKey => text()();
  TextColumn get method => text()();
  TextColumn get path => text()();
  TextColumn get body => text().nullable()();

  /// İş bitince (başarı ya da kalıcı hata) bayatlatılacak depo anahtarları
  /// (JSON dizi) — sunucudaki doğru hal ekrana gelsin.
  TextColumn get staleKeys => text().withDefault(const Constant('[]'))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
}

/// Uygulamanın yerel veritabanı (skill: flutter-data-layer). Kullanıcıya ait
/// veridir: çıkışta / hesap silmede [clearAll].
@DriftDatabase(tables: [Entities, Collections, Outbox])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'app_store'));

  @override
  int get schemaVersion => 2;

  /// Önbellek tabloları (entities, collections) şema değişirse yeniden kurulur
  /// (veri sunucudan tekrar gelir). Bekleyen değişiklik kuyruğu (outbox)
  /// kullanıcının işidir: ona yalnızca gerçek göç yazılır, silinmez.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      for (final table in <TableInfo<Table, Object?>>[entities, collections]) {
        await m.deleteTable(table.actualTableName);
        await m.createTable(table);
      }
      if (from < 2) await m.createTable(outbox);
    },
  );

  Future<void> clearAll() => transaction(() async {
    await delete(entities).go();
    await delete(collections).go();
    await delete(outbox).go();
  });
}
