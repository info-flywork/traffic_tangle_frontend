import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:purchases_ui_flutter/purchases_ui_flutter.dart';
import 'package:traffic_tangle/core/integrations/integration_config.dart';
import 'package:traffic_tangle/core/network/network_manager.dart';
import 'package:traffic_tangle/core/purchases/purchase_service.dart';
import 'package:traffic_tangle/data/model/billing/entitlements.dart';

/// RevenueCat: app_user_id = backend kullanıcı kimliği (girişte `logIn`).
/// Anahtar yoksa servis kapalı kalır.
class RevenueCatPurchaseService extends PurchaseService with EntitlementsApi {
  RevenueCatPurchaseService(this.network);

  @override
  final NetworkManager network;

  Entitlements _current = Entitlements.none;
  final _controller = StreamController<Entitlements>.broadcast();
  bool _configured = false;

  void _set(Entitlements e) {
    _current = e;
    _controller.add(e);
  }

  @override
  Stream<Entitlements> get entitlements => _controller.stream;

  @override
  Entitlements get current => _current;

  Future<void>? _configuring;

  /// Tek seferlik ve sıradan bağımsız: açılışta ilk kareden SONRA başlar
  /// (Integrations.initializeDeferred); oturum / paywall ondan önce gelirse
  /// aynı kurulumu bekler — kullanıcı RevenueCat'te kimliksiz kalmaz.
  @override
  Future<void> configure() => _configuring ??= _configure();

  Future<void> _configure() async {
    if (_configured || !IntegrationConfig.hasRevenueCat) return;
    final key = Platform.isIOS
        ? IntegrationConfig.revenueCatAppleKey
        : IntegrationConfig.revenueCatGoogleKey;
    if (key.isEmpty || key.startsWith('__')) return;
    await Purchases.configure(PurchasesConfiguration(key));
    _configured = true;
    // Mağaza tarafında değişiklik (yenileme, iade, başka cihazda alım) →
    // sunucudan tekrar oku
    Purchases.addCustomerInfoUpdateListener((_) => unawaited(refresh()));
  }

  @override
  Future<void> onSignedIn(String backendUserId) async {
    await configure();
    if (_configured) await Purchases.logIn(backendUserId);
    await refresh();
  }

  @override
  Future<void> onSignedOut() async {
    await configure();
    if (_configured) {
      try {
        if (!(await Purchases.isAnonymous)) await Purchases.logOut();
      } on Object catch (_) {}
    }
    _set(Entitlements.none);
  }

  @override
  Future<PaywallOutcome> showPaywall({String? offering}) async {
    await configure();
    if (!_configured) return PaywallOutcome.notPresented;
    final result = offering == null
        ? await RevenueCatUI.presentPaywall()
        : await RevenueCatUI.presentPaywall(
            offering: (await Purchases.getOfferings()).getOffering(offering),
          );
    return _after(result);
  }

  @override
  Future<PaywallOutcome> showPaywallIfNeeded() async {
    await configure();
    if (!_configured) return PaywallOutcome.notPresented;
    return _after(
      await RevenueCatUI.presentPaywallIfNeeded(
        IntegrationConfig.premiumEntitlement,
      ),
    );
  }

  Future<PaywallOutcome> _after(PaywallResult r) async {
    switch (r) {
      case PaywallResult.purchased:
      case PaywallResult.restored:
        // Sunucu RevenueCat'ten doğrulasın (webhook gecikse de premium hemen
        // açılır)
        _set(await fetchEntitlements(verify: true));
        return r == PaywallResult.purchased
            ? PaywallOutcome.purchased
            : PaywallOutcome.restored;
      case PaywallResult.cancelled:
        return PaywallOutcome.cancelled;
      case PaywallResult.notPresented:
        return PaywallOutcome.notPresented;
      case PaywallResult.error:
        return PaywallOutcome.error;
    }
  }

  @override
  Future<Entitlements> restore() async {
    if (_configured) await Purchases.restorePurchases();
    final e = await fetchEntitlements(verify: true);
    _set(e);
    return e;
  }

  @override
  Future<Set<String>> restoreProducts() async {
    await configure();
    if (!_configured) throw StateError('RevenueCat yapılandırılmadı');
    final info = await Purchases.restorePurchases();
    // Premium durumu da sunucuyla eşitlensin; ağ yoksa geri yükleme bozulmaz
    unawaited(refresh());
    return {
      for (final t in info.nonSubscriptionTransactions) t.productIdentifier,
      ...info.allPurchasedProductIdentifiers,
    };
  }

  @override
  Future<Entitlements> refresh() async {
    try {
      _set(await fetchEntitlements());
    } on Object catch (_) {
      // ağ yok: son bilinen durum kalır
    }
    return _current;
  }

  final Map<String, StoreProduct> _products = {};

  Future<void> _loadProducts(List<String> ids) async {
    final missing = ids.where((id) => !_products.containsKey(id)).toList();
    if (missing.isEmpty) return;
    final list = await Purchases.getProducts(
      missing,
      productCategory: ProductCategory.nonSubscription,
    );
    for (final p in list) {
      _products[p.identifier] = p;
    }
  }

  @override
  Future<Map<String, String>> productPrices(List<String> productIds) async {
    await configure();
    if (!_configured) return const {};
    try {
      await _loadProducts(productIds);
    } on Object catch (_) {
      return const {};
    }
    return {
      for (final id in productIds)
        if (_products[id] != null) id: _products[id]!.priceString,
    };
  }

  @override
  Future<ProductPurchaseOutcome> purchaseProduct(String productId) async {
    await configure();
    if (!_configured) return ProductPurchaseOutcome.unavailable;
    try {
      await _loadProducts([productId]);
      final product = _products[productId];
      if (product == null) return ProductPurchaseOutcome.unavailable;
      await Purchases.purchase(PurchaseParams.storeProduct(product));
      return ProductPurchaseOutcome.purchased;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      return switch (code) {
        PurchasesErrorCode.purchaseCancelledError =>
          ProductPurchaseOutcome.cancelled,
        PurchasesErrorCode.productNotAvailableForPurchaseError ||
        PurchasesErrorCode.purchaseNotAllowedError ||
        PurchasesErrorCode.storeProblemError =>
          ProductPurchaseOutcome.unavailable,
        _ => ProductPurchaseOutcome.error,
      };
    } on Object catch (_) {
      return ProductPurchaseOutcome.error;
    }
  }
}
