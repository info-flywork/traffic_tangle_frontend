import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traffic_tangle/domain/store/store_catalog.dart';

/// "Reklamları kaldır" bayrağı: cihazda kalıcı (SharedPreferences). Açıkken
/// geçiş reklamı gösterilmez; ödüllü reklam (oyuncunun isteği) açık kalır.
/// Satın alımları geri yükleme bayrağı yeniden açar.
class NoAdsStore {
  NoAdsStore(this._prefs)
    : active = ValueNotifier(_prefs.getBool(key) ?? false);

  static const key = 'remove_ads';

  final SharedPreferences _prefs;

  /// Reklamsız paket alındı mı (ekranlar dinleyebilir).
  final ValueNotifier<bool> active;

  bool get isActive => active.value;

  Future<void> activate() async {
    active.value = true;
    await _prefs.setBool(key, true);
  }

  /// Reklamları kaldıran ürün kimlikleri (katalogdan).
  static Set<String> get productIds => {
    for (final p in StoreCatalog.bundles)
      if (p.removeAds) p.id,
  };

  /// Sahip olunan ürünler arasında reklamsız paket varsa bayrağı açar.
  /// Play kimliği "ürün:plan" biçiminde gelebilir; yalnız ürün kısmına
  /// bakılır. Reklamsız paket bulunduysa true.
  Future<bool> applyOwnedProducts(Iterable<String> ownedIds) async {
    final ids = productIds;
    final found = ownedIds.any((id) => ids.contains(id.split(':').first));
    if (found) await activate();
    return found;
  }
}
