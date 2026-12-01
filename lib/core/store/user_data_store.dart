import 'package:traffic_tangle/core/store/entity_store.dart';

/// Kullanıcıya ait yerel veriyi siler (çıkış / hesap silme — SessionManager).
/// DI, oluşturduğu `EntityStore`'u buraya bağlar; önceki kullanıcının verisi
/// bir sonraki girişte görünmez.
abstract final class UserDataStore {
  static EntityStore? _store;

  /// DI kaydı (integrate) çağırır.
  static EntityStore attach(EntityStore store) => _store = store;

  static Future<void> clear() async => _store?.clear();
}
