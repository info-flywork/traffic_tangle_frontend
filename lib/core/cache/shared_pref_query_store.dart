import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:traffic_tangle/core/cache/query_cache.dart';

/// QueryCache'in disk katmanı: SharedPreferences açılışta zaten belleğe
/// yüklendiği için okuma EŞZAMANLI — ilk karede veri hazır.
/// Yalnızca işaretli (`persist:`) anahtarlar yazılır; büyük değer (> 512 KB)
/// yazılmaz (yalnızca ana ekranların özetleri için).
final class SharedPrefQueryStore implements PersistentQueryStore {
  SharedPrefQueryStore(this._prefs);

  final SharedPreferences _prefs;
  static const _prefix = 'qc:';
  static const int _maxBytes = 512 * 1024;

  @override
  bool contains(String key) => _prefs.containsKey('$_prefix$key');

  @override
  ({Map<String, dynamic> json, DateTime at})? read(String key) {
    final raw = _prefs.getString('$_prefix$key');
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return (
        json: m['data'] as Map<String, dynamic>,
        at: DateTime.fromMillisecondsSinceEpoch(m['at'] as int),
      );
    } on Object {
      return null;
    }
  }

  @override
  void write(String key, Map<String, dynamic> json, DateTime at) {
    final raw = jsonEncode({'at': at.millisecondsSinceEpoch, 'data': json});
    if (raw.length > _maxBytes) return;
    _prefs.setString('$_prefix$key', raw).ignore();
  }

  @override
  void removeWhere(bool Function(String key) test) {
    for (final k in _prefs.getKeys().where((k) => k.startsWith(_prefix))) {
      if (test(k.substring(_prefix.length))) _prefs.remove(k).ignore();
    }
  }

  @override
  void clear() => removeWhere((_) => true);
}
