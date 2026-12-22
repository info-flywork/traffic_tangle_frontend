import 'dart:async';

import 'package:traffic_tangle/core/network/network_manager.dart';
import 'package:traffic_tangle/core/session/session_manager.dart';
import 'package:traffic_tangle/core/utils/enum/request_type.dart';
import 'package:traffic_tangle/data/model/billing/entitlements.dart';

enum PaywallOutcome { purchased, restored, cancelled, notPresented, error }

/// Tek seferlik (tüketilebilir) ürün satın almanın sonucu.
enum ProductPurchaseOutcome { purchased, cancelled, unavailable, error }

/// Satın alma ve premium. Paywall RevenueCat'in (panelden tasarlanan)
/// paywall'ıdır; satın alma sonrası premium durumu SUNUCUDAN doğrulanır (POST
/// /billing/sync) — istemcinin "aldım" demesine güvenilmez.
abstract class PurchaseService implements SessionHook {
  /// Son bilinen premium durumu (sunucudan) — ekranlar / BLoC'lar dinler.
  Stream<Entitlements> get entitlements;
  Entitlements get current;
  bool get isPremium => current.premium;

  Future<void> configure();

  /// Paywall'ı gösterir; satın alındı / geri yüklendiyse sunucuyla eşitler.
  Future<PaywallOutcome> showPaywall({String? offering});

  /// Gerekliyse (premium değilse) paywall; premium ise hiçbir şey göstermez →
  /// `notPresented`.
  Future<PaywallOutcome> showPaywallIfNeeded();
  Future<Entitlements> restore();
  Future<Entitlements> refresh();

  /// Mağazadan yerelleştirilmiş fiyat etiketleri (ürün kimliği → "₺49,99").
  /// Ulaşılamayan ürün haritada yer almaz.
  Future<Map<String, String>> productPrices(List<String> productIds);

  /// Coin paketi gibi tüketilebilir ürünü satın alır.
  Future<ProductPurchaseOutcome> purchaseProduct(String productId);

  /// Satın alımları mağazadan geri yükler; sahip olunan tek seferlik ürün
  /// kimliklerini döner (ör. reklamsız paket). Mağazaya ulaşılamazsa hata
  /// fırlatır.
  Future<Set<String>> restoreProducts();
}

/// Sunucu ucu çağrıları (backend şablonu: GET /me/entitlements, POST
/// /billing/sync).
mixin EntitlementsApi {
  NetworkManager get network;

  Future<Entitlements> fetchEntitlements({bool verify = false}) async {
    final r = await network.send<Entitlements>(
      path: verify ? '/billing/sync' : '/me/entitlements',
      method: verify ? RequestType.post : RequestType.get,
      parserModel: Entitlements.fromJson,
    );
    return r ?? Entitlements.none;
  }
}

/// Mock modu: satın alma her zaman başarılı, premium bellekte.
class MockPurchaseService extends PurchaseService {
  MockPurchaseService({bool premium = false})
    : _current = premium ? _premium : Entitlements.none;

  static const _premium = Entitlements(
    isPremium: true,
    entitlements: [EntitlementItem(id: 'premium')],
  );

  Entitlements _current;
  final Set<String> _owned = {};
  final _controller = StreamController<Entitlements>.broadcast();

  void _set(Entitlements e) {
    _current = e;
    _controller.add(e);
  }

  @override
  Stream<Entitlements> get entitlements => _controller.stream;

  @override
  Entitlements get current => _current;

  @override
  Future<void> configure() async {}

  @override
  Future<PaywallOutcome> showPaywall({String? offering}) async {
    _set(_premium);
    return PaywallOutcome.purchased;
  }

  @override
  Future<PaywallOutcome> showPaywallIfNeeded() async =>
      isPremium ? PaywallOutcome.notPresented : showPaywall();

  @override
  Future<Entitlements> restore() async => _current;

  @override
  Future<Entitlements> refresh() async => _current;

  @override
  Future<Map<String, String>> productPrices(List<String> productIds) async =>
      const {};

  @override
  Future<ProductPurchaseOutcome> purchaseProduct(String productId) async {
    _owned.add(productId);
    return ProductPurchaseOutcome.purchased;
  }

  @override
  Future<Set<String>> restoreProducts() async => {..._owned};

  @override
  Future<void> onSignedIn(String backendUserId) async {}

  @override
  Future<void> onSignedOut() async => _set(Entitlements.none);
}
