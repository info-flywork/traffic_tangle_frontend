part of '../store_view.dart';

mixin StoreViewMixin on State<StoreView> {
  StoreBloc get _bloc => context.read<StoreBloc>();
  int _missing = 0;

  void onRemoveAds() => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(LocaleKeys.store_coming_soon.tr())),
  );

  void onBuyPack(StoreProduct product) =>
      _bloc.add(StoreProductBought(product));

  void onBuyLives() {
    _missing = GameConfig.livesRefillPrice - _bloc.state.progress.coins;
    _bloc.add(const StoreLivesBought());
  }

  /// Güçlendirici: önce onay, onaylanırsa satın alma.
  Future<void> onBoosterTap(StoreBooster booster) async {
    _missing = booster.price - _bloc.state.progress.coins;
    final ok = await _showPopup<bool>(
      context,
      (_) => _StoreConfirmPopup(booster: booster),
    );
    if ((ok ?? false) && mounted) _bloc.add(StoreBoosterBought(booster));
  }

  Future<void> onResult(BuildContext context, StoreState state) async {
    final result = state.result!;
    if (result is StoreLivesFull || result is StoreLivesAdded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (result is StoreLivesFull
                    ? LocaleKeys.lives_store_full
                    : LocaleKeys.lives_full)
                .tr(),
          ),
        ),
      );
      _bloc.add(const StoreResultShown());
      return;
    }
    if (result is StorePurchaseFailed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (result.unavailable
                    ? LocaleKeys.store_purchase_unavailable
                    : LocaleKeys.store_purchase_failed)
                .tr(),
          ),
        ),
      );
      _bloc.add(const StoreResultShown());
      return;
    }
    await _showPopup<void>(
      context,
      (_) => result is StoreNotEnoughCoins
          ? _StoreNoCoinPopup(missing: _missing)
          : _StoreSuccessPopup(result: result),
    );
    if (mounted) _bloc.add(const StoreResultShown());
  }
}
