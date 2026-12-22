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
    this.colorBox = 0,
    this.unlimitedHours = 0,
    this.removeAds = false,
    this.title = '',
    this.bonus = 0,
  });

  /// Mağaza ürün kimliği (RevenueCat / App Store / Play).
  final String id;
  final String priceLabel;
  final int coins;
  final int freezeTime;
  final int magicWand;
  final StoreBadge? badge;
  final int colorBox;
  final int unlimitedHours;
  final bool removeAds;
  final String title;
  final int bonus;
  int get totalCoins => coins + bonus;
  String get contents => [
    if (removeAds) 'Reklamsız oyun',
    if (coins > 0) '$coins altın',
    if (bonus > 0) '+$bonus bonus altın',
    if (unlimitedHours > 0) '$unlimitedHours saat sınırsız can',
    if (magicWand > 0) '$magicWand sihirli çubuk',
    if (freezeTime > 0) '$freezeTime süre dondurma',
    if (colorBox > 0) '$colorBox renk kutusu',
  ].join(' • ');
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

  static const bundles = [
    StoreProduct(
      id: 'tt_no_ads_v1',
      title: 'Reklamları Kaldır',
      coins: 0,
      bonus: 0,
      priceLabel: '₺499,99',
      removeAds: true,
    ),
    StoreProduct(
      id: 'tt_no_ads_plus_v1',
      title: 'Reklamsız Paket',
      coins: 2000,
      bonus: 200,
      priceLabel: '₺799,99',
      freezeTime: 3,
      magicWand: 3,
      colorBox: 3,
      removeAds: true,
    ),
    StoreProduct(
      id: 'tt_boost_v1',
      title: 'Boost Paketi',
      coins: 6000,
      bonus: 600,
      priceLabel: '₺599,99',
      unlimitedHours: 1,
      freezeTime: 2,
      magicWand: 2,
      colorBox: 2,
    ),
    StoreProduct(
      id: 'tt_mega_v1',
      title: 'Mega Paket',
      coins: 10000,
      bonus: 1000,
      priceLabel: '₺1.299,99',
      unlimitedHours: 3,
      freezeTime: 3,
      magicWand: 3,
      colorBox: 3,
    ),
    StoreProduct(
      id: 'tt_ultra_v1',
      title: 'Ultra Paket',
      coins: 16000,
      bonus: 1600,
      priceLabel: '₺1.999,99',
      unlimitedHours: 6,
      freezeTime: 6,
      magicWand: 6,
      colorBox: 6,
    ),
    StoreProduct(
      id: 'tt_epic_v1',
      title: 'Epik Paket',
      coins: 50000,
      bonus: 5000,
      priceLabel: '₺4.999,99',
      unlimitedHours: 18,
      freezeTime: 12,
      magicWand: 12,
      colorBox: 12,
    ),
    StoreProduct(
      id: 'tt_legendary_v1',
      title: 'Efsane Paket',
      coins: 65000,
      bonus: 6500,
      priceLabel: '₺5.999,99',
      unlimitedHours: 24,
      freezeTime: 15,
      magicWand: 15,
      colorBox: 15,
    ),
  ];
  static const goldPacks = [
    StoreProduct(id: 'tt_gold_1000_v1', coins: 1000, priceLabel: '₺119,99'),
    StoreProduct(id: 'tt_gold_5000_v1', coins: 5000, priceLabel: '₺499,99'),
    StoreProduct(id: 'tt_gold_10000_v1', coins: 10000, priceLabel: '₺999,99'),
    StoreProduct(id: 'tt_gold_25000_v1', coins: 25000, priceLabel: '₺1.999,99'),
    StoreProduct(id: 'tt_gold_50000_v1', coins: 50000, priceLabel: '₺3.499,99'),
    StoreProduct(
      id: 'tt_gold_100000_v1',
      coins: 100000,
      priceLabel: '₺5.999,99',
    ),
  ];
  static const boosters = [
    StoreBooster(BoosterType.freezeTime, 200, 3),
    StoreBooster(BoosterType.magicWand, 250, 3),
    StoreBooster(BoosterType.colorBox, 300, 3),
    StoreBooster(BoosterType.hint, 300, 5),
  ];
}
