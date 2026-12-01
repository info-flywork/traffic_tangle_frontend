/// Sorgu önbelleği (bellekte): ekrana dönüşte veri ANINDA görünür, arka planda
/// sessizce tazelenir. Aynı anda gelen aynı istekler tek isteğe indirilir.
/// Değişiklik (ekle / sil / güncelle) sonrası ilgili anahtarlar `invalidate`.
///
/// Repository kullanımı:
/// ```dart
/// Stream<CvList> watchCvs() => _cache.watch('cvs', _fetchCvs);
/// Future<void> deleteCv(String id) async {
///   await _network.send(...);
///   _cache.invalidate('cvs'); // cvs, cvs:detail:… hepsi
/// }
/// ```
/// BLoC kullanımı (yükleniyor yalnızca önbellek boşken):
/// ```dart
/// if (!_repo.hasCvs) emit(const MyCvsLoading());
/// await emit.forEach(_repo.watchCvs(), onData: MyCvsLoaded.new,
///     onError: (e, _) => MyCvsError(e.toString()));
/// ```
///
/// **Kalıcı (disk) katman — yalnızca işaretli anahtarlar**
/// (skill: flutter-data-layer):
/// ```dart
/// Stream<HomeSummary> watchSummary() =>
///     _cache.watch('home:summary', _fetch, persist: HomeSummary.fromJson);
/// ```
/// Uygulama açılışında son değer diskten EŞZAMANLI okunur → ilk karede veri
/// var (iskelet bile görünmez), yenisi arka planda gelir. Yalnızca ana ekranlar
/// (bootstrap, ana akışın ilk sayfası, profil) işaretlenir; çıkışta silinir.
final class QueryCache {
  QueryCache({DateTime Function()? clock, PersistentQueryStore? store})
    : _now = clock ?? DateTime.now {
    _store = store;
  }

  /// Uygulama geneli tek önbellek (testlerde yeni örnek verilir).
  static final QueryCache instance = QueryCache();

  final DateTime Function() _now;
  PersistentQueryStore? _store;
  final _entries = <String, _Entry>{};
  final _inFlight = <String, Future<Object?>>{};
  final _persisted = <String, Object? Function(Map<String, dynamic>)>{};

  /// AppInit: SharedPreferences hazır olunca disk katmanını bağlar.
  void attach(PersistentQueryStore store) => _store = store;

  /// Önbellekte değer var mı (süresi geçmiş olsa da; diskteki dahil).
  bool has(String key) =>
      _entries.containsKey(key) || (_store?.contains(key) ?? false);

  /// Önbellekteki değer (yoksa null).
  T? peek<T>(String key) => _entries[key]?.value as T?;

  /// Önbellek → (bayatsa) ağ. [staleAfter] içinde alınmışsa ağa gitmez.
  /// [force]: önbelleği yok say (aşağı çekip yenileme).
  Future<T> fetch<T>(
    String key,
    Future<T> Function() load, {
    Duration staleAfter = const Duration(minutes: 5),
    bool force = false,
    T Function(Map<String, dynamic> json)? persist,
  }) async {
    if (persist != null) _persisted[key] = persist;
    final e = _entries[key] ?? _restore(key, persist);
    if (!force && e != null && _now().difference(e.at) < staleAfter) {
      return e.value as T;
    }
    return _load(key, load);
  }

  /// Önce önbellekteki değer (varsa, hemen), sonra bayatsa ağdaki yeni değer.
  /// Önbellek doluyken ağ hatası akışı bozmaz (eski veri ekranda kalır).
  Stream<T> watch<T>(
    String key,
    Future<T> Function() load, {
    Duration staleAfter = const Duration(minutes: 5),
    bool force = false,
    T Function(Map<String, dynamic> json)? persist,
  }) async* {
    if (persist != null) _persisted[key] = persist;
    final e = _entries[key] ?? _restore(key, persist);
    if (e != null) yield e.value as T;
    if (!force && e != null && _now().difference(e.at) < staleAfter) return;
    try {
      final fresh = await _load(key, load);
      if (e == null || fresh != e.value) yield fresh;
    } on Object {
      if (e == null) rethrow;
    }
  }

  /// Değişiklikten sonra: anahtar ve onunla başlayan (`key:`) tüm anahtarlar
  /// **bayat** olur — değer SİLİNMEZ: ekrana dönüşte eski veri anında görünür
  /// (yükleniyor yok), yenisi arkada gelir. Diskteki kopya silinir (yeni
  /// açılışta bayat değer taze sanılmasın).
  ///
  /// Not: birden çok ekranda görünen veri / listeler için `EntityStore`
  /// (canlı: değişiklik açık ekranlara aynı anda yansır); QueryCache tek
  /// ekranın özeti içindir.
  void invalidate(String key) {
    bool hit(String k) => k == key || k.startsWith('$key:');
    final stale = DateTime.fromMillisecondsSinceEpoch(0);
    for (final k in _entries.keys.where(hit).toList()) {
      _entries[k] = _Entry(_entries[k]!.value, stale);
    }
    _store?.removeWhere(hit);
  }

  /// Değeri tamamen sil (ör. silinen kaydın detayı) — sonraki açılış yükler.
  void remove(String key) {
    bool hit(String k) => k == key || k.startsWith('$key:');
    _entries.removeWhere((k, _) => hit(k));
    _store?.removeWhere(hit);
  }

  /// Değişikliğin sonucunu doğrudan yaz (ör. kaydedilen CV) — yeniden çekmeden.
  void put<T>(String key, T value) {
    _entries[key] = _Entry(value, _now());
    _write(key, value);
  }

  /// Çıkış / hesap silme: kullanıcıya ait her şey (disk dahil).
  void clear() {
    _entries.clear();
    _inFlight.clear();
    _store?.clear();
  }

  /// Diskteki son değer → bellek (kayıt zamanıyla: bayatsa watch tazeler).
  /// Model değiştiyse (eski sürüm) okunamayan kayıt sessizce silinir.
  _Entry? _restore<T>(String key, T Function(Map<String, dynamic>)? persist) {
    final raw = persist == null ? null : _store?.read(key);
    if (raw == null) return null;
    try {
      final e = _Entry(persist!(raw.json), raw.at);
      _entries[key] = e;
      return e;
    } on Object {
      _store?.removeWhere((k) => k == key);
      return null;
    }
  }

  void _write(String key, Object? value) {
    if (!_persisted.containsKey(key) || _store == null) return;
    try {
      // BaseModel / json_serializable modelleri toJson verir
      final json = (value as dynamic).toJson() as Map<String, dynamic>;
      _store!.write(key, json, _now());
    } on Object {
      // toJson yoksa diske yazılmaz (yalnızca bellekte)
    }
  }

  Future<T> _load<T>(String key, Future<T> Function() load) async {
    final running = _inFlight[key];
    if (running != null) return await running as T;
    final future = load();
    _inFlight[key] = future;
    try {
      final value = await future;
      _entries[key] = _Entry(value, _now());
      _write(key, value);
      return value;
    } finally {
      _inFlight.remove(key)?.ignore();
    }
  }
}

final class _Entry {
  _Entry(this.value, this.at);
  final Object? value;
  final DateTime at;
}

/// Kalıcı katmanın arayüzü — uygulamada [SharedPrefQueryStore], testte bellek.
abstract interface class PersistentQueryStore {
  bool contains(String key);
  ({Map<String, dynamic> json, DateTime at})? read(String key);
  void write(String key, Map<String, dynamic> json, DateTime at);
  void removeWhere(bool Function(String key) test);
  void clear();
}
