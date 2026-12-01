import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_event.dart';
import 'package:traffic_tangle/presentation/store/bloc/store_state.dart';

/// Mağaza. Gerçek ödeme henüz bağlı değil: coin paketleri ve Başlangıç
/// Paketi içeriği doğrudan (yerelde) eklenir; mağaza ürünleri bağlanınca
/// [_onProduct] ödeme servisini çağıracak.
class StoreBloc extends Bloc<StoreEvent, StoreState> {
  StoreBloc(this._progress) : super(StoreState(progress: _progress.current)) {
    on<StoreStarted>(_onStarted);
    on<StoreProgressChanged>(
      (e, emit) => emit(state.copyWith(progress: e.progress)),
    );
    on<StoreProductBought>(_onProduct);
    on<StoreBoosterBought>(_onBooster);
    on<StoreResultShown>((_, emit) => emit(state.copyWith(clearResult: true)));
  }

  final ProgressRepository _progress;
  StreamSubscription<dynamic>? _sub;

  void _onStarted(StoreStarted e, Emitter<StoreState> emit) {
    unawaited(_sub?.cancel());
    _sub = _progress.watchProgress().listen(
      (p) => add(StoreProgressChanged(p)),
    );
  }

  Future<void> _onProduct(
    StoreProductBought e,
    Emitter<StoreState> emit,
  ) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true));
    // TODO(store): gerçek ödeme (RevenueCat ürünü) + sunucu doğrulaması.
    await _progress.grantProduct(e.product, starter: e.starter);
    emit(
      state.copyWith(
        busy: false,
        progress: _progress.current,
        result: StoreCoinsAdded(e.product.coins),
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

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
