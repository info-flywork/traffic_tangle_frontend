import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/data/model/progress/booster_type.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';

/// Satın almanın sonucu: başarı penceresi ya da yetersiz coin.
sealed class StoreResult extends Equatable {
  const StoreResult();
}

final class StoreCoinsAdded extends StoreResult {
  const StoreCoinsAdded(this.coins);

  final int coins;

  @override
  List<Object?> get props => [coins];
}

final class StoreBoosterAdded extends StoreResult {
  const StoreBoosterAdded(this.type);

  final BoosterType type;

  @override
  List<Object?> get props => [type];
}

final class StoreNotEnoughCoins extends StoreResult {
  const StoreNotEnoughCoins();

  @override
  List<Object?> get props => [];
}

final class StoreState extends Equatable {
  const StoreState({required this.progress, this.busy = false, this.result});

  final PlayerProgress progress;

  /// Satın alma sürüyor (çift dokunuşu engeller).
  final bool busy;
  final StoreResult? result;

  StoreState copyWith({
    PlayerProgress? progress,
    bool? busy,
    StoreResult? result,
    bool clearResult = false,
  }) => StoreState(
    progress: progress ?? this.progress,
    busy: busy ?? this.busy,
    result: clearResult ? null : result ?? this.result,
  );

  @override
  List<Object?> get props => [progress, busy, result];
}
