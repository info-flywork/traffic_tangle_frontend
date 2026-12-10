import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';
import 'package:traffic_tangle/domain/store/store_catalog.dart';

sealed class StoreEvent extends Equatable {
  const StoreEvent();

  @override
  List<Object?> get props => [];
}

final class StoreStarted extends StoreEvent {
  const StoreStarted();
}

final class StoreProgressChanged extends StoreEvent {
  const StoreProgressChanged(this.progress);

  final PlayerProgress progress;

  @override
  List<Object?> get props => [progress];
}

/// Gerçek parayla ürün (coin paketi / Başlangıç Paketi).
final class StoreProductBought extends StoreEvent {
  const StoreProductBought(this.product, {this.starter = false});

  final StoreProduct product;
  final bool starter;

  @override
  List<Object?> get props => [product.id, starter];
}

/// Onaydan sonra güçlendiriciyi coin ile al.
final class StoreBoosterBought extends StoreEvent {
  const StoreBoosterBought(this.booster);

  final StoreBooster booster;

  @override
  List<Object?> get props => [booster.type];
}

/// Başarı penceresi kapandı.
final class StoreResultShown extends StoreEvent {
  const StoreResultShown();
}

/// Mağaza fiyatları yüklendi.
final class StorePricesLoaded extends StoreEvent {
  const StorePricesLoaded(this.prices);

  final Map<String, String> prices;

  @override
  List<Object?> get props => [prices];
}

/// Coin ile canları doldur.
final class StoreLivesBought extends StoreEvent {
  const StoreLivesBought();
}
