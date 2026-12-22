import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/data/model/progress/booster_type.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';

/// Satın almanın sonucu: başarı penceresi ya da yetersiz coin.
sealed class StoreResult extends Equatable {
  const StoreResult();
}

final class StoreCoinsAdded extends StoreResult {
  const StoreCoinsAdded(this.coins, [this.contents]);
  final String? contents;

  final int coins;

  @override
  List<Object?> get props => [coins, contents];
}

final class StoreBoosterAdded extends StoreResult {
  const StoreBoosterAdded(this.type);

  final BoosterType type;

  @override
  List<Object?> get props => [type];
}

/// Gerçek parayla satın alma tamamlanamadı (iptal hariç).
final class StorePurchaseFailed extends StoreResult {
  const StorePurchaseFailed({this.unavailable = false});

  final bool unavailable;

  @override
  List<Object?> get props => [unavailable];
}

final class StoreLivesAdded extends StoreResult {
  const StoreLivesAdded();

  @override
  List<Object?> get props => [];
}

/// Canlar zaten dolu.
final class StoreLivesFull extends StoreResult {
  const StoreLivesFull();

  @override
  List<Object?> get props => [];
}

final class StoreNotEnoughCoins extends StoreResult {
  const StoreNotEnoughCoins();

  @override
  List<Object?> get props => [];
}

final class StoreState extends Equatable {
  const StoreState({
    required this.progress,
    this.busy = false,
    this.result,
    this.prices = const {},
  });

  final PlayerProgress progress;

  /// Mağazadan gelen yerelleştirilmiş fiyatlar (ürün kimliği → etiket).
  final Map<String, String> prices;

  /// Satın alma sürüyor (çift dokunuşu engeller).
  final bool busy;
  final StoreResult? result;

  StoreState copyWith({
    PlayerProgress? progress,
    bool? busy,
    StoreResult? result,
    bool clearResult = false,
    Map<String, String>? prices,
  }) => StoreState(
    prices: prices ?? this.prices,
    progress: progress ?? this.progress,
    busy: busy ?? this.busy,
    result: clearResult ? null : result ?? this.result,
  );

  @override
  List<Object?> get props => [progress, busy, result, prices];
}
