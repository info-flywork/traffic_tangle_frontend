import 'package:traffic_tangle/data/model/progress/booster_type.dart';

/// Gerçek parayla satılan ürün (coin paketi / Başlangıç Paketi). Fiyat
/// etiketi şimdilik sabit; mağaza ürünleri bağlanınca mağazadan gelecek.
class StoreProduct {
  const StoreProduct({
    required this.id,
    required this.priceLabel,
    required this.coins,
    this.freezeTime = 0,
    this.magicWand = 0,
    this.badge,
  });

  /// Mağaza ürün kimliği (RevenueCat / App Store / Play).
  final String id;
  final String priceLabel;
  final int coins;
  final int freezeTime;
  final int magicWand;
  final StoreBadge? badge;
}

/// Kart rozeti: "+%20" ya da "EN İYİ".
enum StoreBadge { bonus20, bestValue }

/// Coin ile satılan güçlendirici paketi (stoğa [quantity] adet eklenir).
class StoreBooster {
  const StoreBooster(this.type, this.price, this.quantity);

  final BoosterType type;
  final int price;
  final int quantity;
}

/// Figma Redesign – Clean · 04 Store ürün listesi.
abstract final class StoreCatalog {
  static const starterPack = StoreProduct(
    id: 'starter_pack',
    priceLabel: '₺49,99',
    coins: 1000,
    freezeTime: 2,
    magicWand: 2,
  );

  /// Reklamları kaldır (tek seferlik; ödeme bağlanınca etkinleşir).
  static const removeAdsPrice = '₺99,99';

  static const coinPacks = [
    StoreProduct(id: 'traffic_tangle_500', priceLabel: '₺49,99', coins: 500),
    StoreProduct(
      id: 'traffic_tangle_1200',
      priceLabel: '₺99,99',
      coins: 1200,
      badge: StoreBadge.bonus20,
    ),
    StoreProduct(
      id: 'traffic_tangle_3000',
      priceLabel: '₺199,99',
      coins: 3000,
      badge: StoreBadge.bestValue,
    ),
  ];

  static const boosters = [
    StoreBooster(BoosterType.freezeTime, 200, 3),
    StoreBooster(BoosterType.magicWand, 250, 3),
    StoreBooster(BoosterType.colorBox, 300, 3),
    StoreBooster(BoosterType.hint, 300, 5),
  ];
}
