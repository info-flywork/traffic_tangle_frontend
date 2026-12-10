part of '../store_view.dart';

/// Popup kabı: koyu örtü üstünde ortalanmış beyaz kart.
Future<T?> _showPopup<T>(
  BuildContext context,
  Widget Function(BuildContext) b,
) => showDialog<T>(
  context: context,
  barrierColor: const Color(0x990A0826),
  builder: (ctx) => Dialog(
    backgroundColor: Colors.transparent,
    elevation: 0,
    insetPadding: const EdgeInsets.symmetric(horizontal: 16),
    child: b(ctx),
  ),
);

Widget _popupBody(Widget header, List<Widget> buttons, {Widget? middle}) =>
    Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        header,
        ?middle,
        Column(mainAxisSize: MainAxisSize.min, spacing: 14, children: buttons),
      ],
    );

/// Güçlendirici satın alma onayı.
class _StoreConfirmPopup extends StatelessWidget {
  const _StoreConfirmPopup({required this.booster});

  final StoreBooster booster;

  @override
  Widget build(BuildContext context) {
    final name = _boosterName(booster.type);
    return AppPopupCard(
      onClose: () => Navigator.pop(context, false),
      child: _popupBody(
        AppPopupHeader(
          art: _boosterArt(booster.type).image(fit: BoxFit.contain),
          title: name,
          body: LocaleKeys.store_confirm_short_body.tr(
            args: ['${booster.quantity}', name, '${booster.price}'],
          ),
        ),
        [
          AppPopupButton(
            label: LocaleKeys.store_confirm_buy_short.tr(),
            style: AppPopupButtonStyle.green,
            price: booster.price,
            onTap: () => Navigator.pop(context, true),
          ),
          AppPopupButton(
            label: LocaleKeys.store_confirm_cancel.tr(),
            style: AppPopupButtonStyle.secondary,
            onTap: () => Navigator.pop(context, false),
          ),
        ],
      ),
    );
  }
}

/// Figma Popup · Satın Alındı.
class _StoreSuccessPopup extends StatelessWidget {
  const _StoreSuccessPopup({required this.result});

  final StoreResult result;

  @override
  Widget build(BuildContext context) {
    final r = result;
    final (art, body) = switch (r) {
      StoreCoinsAdded(:final coins) => (
        Assets.images.imgStoreCoins2,
        LocaleKeys.store_success_coins_short.tr(args: [_thousands(coins)]),
      ),
      StoreBoosterAdded(:final type) => (
        _boosterArt(type),
        LocaleKeys.store_success_booster_qty.tr(
          args: [
            '${StoreCatalog.boosters.firstWhere((b) => b.type == type).quantity}',
            _boosterName(type),
          ],
        ),
      ),
      StoreNotEnoughCoins() ||
      StorePurchaseFailed() ||
      StoreLivesAdded() ||
      StoreLivesFull() => (
        Assets.images.imgStoreCoinsS,
        '',
      ),
    };
    return AppPopupCard(
      child: _popupBody(
        AppPopupHeader(
          art: art.image(fit: BoxFit.contain),
          title: LocaleKeys.store_success_title.tr(),
          body: body,
        ),
        [
          AppPopupButton(
            label: LocaleKeys.store_success_ok.tr(),
            style: AppPopupButtonStyle.game,
            onTap: () => Navigator.pop(context),
          ),
        ],
        middle: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: Color(0xFF3CC23A),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_rounded, color: Colors.white, size: 26),
        ),
      ),
    );
  }
}

/// Figma Popup · Yetersiz Altın.
class _StoreNoCoinPopup extends StatelessWidget {
  const _StoreNoCoinPopup({required this.missing});

  final int missing;

  @override
  Widget build(BuildContext context) {
    return AppPopupCard(
      onClose: () => Navigator.pop(context),
      child: _popupBody(
        AppPopupHeader(
          art: Assets.images.imgStoreCoinsS.image(fit: BoxFit.contain),
          title: LocaleKeys.store_no_coin_title.tr(),
          body: LocaleKeys.store_no_coin_body.tr(args: ['$missing']),
        ),
        [
          AppPopupButton(
            label: LocaleKeys.store_confirm_cancel.tr(),
            style: AppPopupButtonStyle.secondary,
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
