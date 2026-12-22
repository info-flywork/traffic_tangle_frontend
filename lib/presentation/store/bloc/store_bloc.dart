import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:traffic_tangle/core/ads/no_ads_store.dart';
import 'package:traffic_tangle/core/purchases/purchase_service.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/domain/store/store_catalog.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_event.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_state.dart';

/// Mağaza. Coin paketleri RevenueCat üzerinden App Store / Google Play'den
/// satın alınır; ödeme tamamlanınca içerik eklenir. Fiyatlar mağazadan gelir.
/// Reklamsız paket alınınca [NoAdsStore] bayrağı kalıcı olarak açılır.
class StoreBloc extends Bloc<StoreEvent, StoreState> {
  StoreBloc(this._progress, this._purchases, {this._noAds})
    : super(StoreState(progress: _progress.current)) {
    on<StoreStarted>(_onStarted);
    on<StoreProgressChanged>(
      (e, emit) => emit(state.copyWith(progress: e.progress)),
    );
    on<StorePricesLoaded>((e, emit) => emit(state.copyWith(prices: e.prices)));
    on<StoreProductBought>(_onProduct);
    on<StoreBoosterBought>(_onBooster);
    on<StoreLivesBought>(_onLives);
    on<StoreResultShown>((_, emit) => emit(state.copyWith(clearResult: true)));
  }

  final ProgressRepository _progress;
  final PurchaseService _purchases;
  final NoAdsStore? _noAds;
  StreamSubscription<dynamic>? _sub;

  void _onStarted(StoreStarted e, Emitter<StoreState> emit) {
    unawaited(_sub?.cancel());
    _sub = _progress.watchProgress().listen(
      (p) => add(StoreProgressChanged(p)),
    );
    unawaited(_loadPrices());
  }

  Future<void> _loadPrices() async {
    final ids = [
      StoreCatalog.starterPack.id,
      for (final p in StoreCatalog.bundles) p.id,
      for (final p in StoreCatalog.goldPacks) p.id,
      for (final p in StoreCatalog.coinPacks) p.id,
    ];
    final prices = await _purchases.productPrices(ids);
    if (!isClosed && prices.isNotEmpty) add(StorePricesLoaded(prices));
  }

  Future<void> _onProduct(
    StoreProductBought e,
    Emitter<StoreState> emit,
  ) async {
    if (state.busy) return;
    if (e.product.id.startsWith('tt_') &&
        (state.prices[e.product.id] ?? '').isEmpty) {
      emit(
        state.copyWith(result: const StorePurchaseFailed(unavailable: true)),
      );
      return;
    }
    emit(state.copyWith(busy: true));
    final outcome = await _purchases.purchaseProduct(e.product.id);
    if (outcome != ProductPurchaseOutcome.purchased) {
      emit(
        state.copyWith(
          busy: false,
          result: switch (outcome) {
            ProductPurchaseOutcome.cancelled => null,
            ProductPurchaseOutcome.unavailable => const StorePurchaseFailed(
              unavailable: true,
            ),
            _ => const StorePurchaseFailed(),
          },
        ),
      );
      return;
    }
    await _progress.grantProduct(e.product, starter: e.starter);
    if (e.product.removeAds) await _noAds?.activate();
    emit(
      state.copyWith(
        busy: false,
        progress: _progress.current,
        result: StoreCoinsAdded(
          e.product.totalCoins,
          e.product.title.isEmpty ? null : e.product.contents,
        ),
      ),
    );
  }

  Future<void> _onBooster(
    StoreBoosterBought e,
    Emitter<StoreState> emit,
  ) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true));
    final ok = await _progress.buyBooster(
      e.booster.type,
      e.booster.price,
      quantity: e.booster.quantity,
    );
    emit(
      state.copyWith(
        busy: false,
        progress: _progress.current,
        result: ok
            ? StoreBoosterAdded(e.booster.type)
            : const StoreNotEnoughCoins(),
      ),
    );
  }

  Future<void> _onLives(StoreLivesBought e, Emitter<StoreState> emit) async {
    if (state.busy) return;
    if (_progress.lives.isFull) {
      return emit(state.copyWith(result: const StoreLivesFull()));
    }
    emit(state.copyWith(busy: true));
    final ok = await _progress.buyLivesRefill();
    emit(
      state.copyWith(
        busy: false,
        progress: _progress.current,
        result: ok ? const StoreLivesAdded() : const StoreNotEnoughCoins(),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
