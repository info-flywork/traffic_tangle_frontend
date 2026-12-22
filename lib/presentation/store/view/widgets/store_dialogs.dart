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
    return CandyCard(
      theme: CandyTheme.pause,
      onClose: () => Navigator.pop(context, false),
      child: _popupBody(
        CandyHeader(
          art: Stack(
            alignment: Alignment.center,
            children: [
              _boosterArt(booster.type).image(height: 104, fit: BoxFit.contain),
              Positioned(
                bottom: 4,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: _gloss(
                    const [Color(0xFFFF819A), Color(0xFFEC104A)],
                    17,
                    const Color(0xFF971033),
                  ),
                  child: _word(
                    '×${booster.quantity}',
                    17,
                    edge: const Color(0xFF8D143C),
                  ),
                ),
              ),
            ],
          ),
          title: name,
          body: LocaleKeys.store_confirm_short_body.tr(
            args: ['${booster.quantity}', name, '${booster.price}'],
          ),
        ),
        [
          CandyButton(
            label: LocaleKeys.store_confirm_buy_short.tr(),
            style: AppPopupButtonStyle.green,
            price: booster.price,
            onTap: () => Navigator.pop(context, true),
          ),
          CandyButton(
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
      StoreCoinsAdded(:final coins, :final contents) => (
        const AssetGenImage('assets/images/shop_pile.png'),
        contents ??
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
        const AssetGenImage('assets/images/shop_stack.png'),
        '',
      ),
    };
    return CandyCard(
      theme: CandyTheme.win,
      child: _popupBody(
        CandyHeader(
          art: art.image(fit: BoxFit.contain),
          title: LocaleKeys.store_success_title.tr(),
          body: body,
        ),
        [
          CandyButton(
            label: LocaleKeys.store_success_ok.tr(),
            symbol: Icons.check_rounded,
            style: AppPopupButtonStyle.game,
            onTap: () => Navigator.pop(context),
          ),
        ],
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
    return CandyCard(
      theme: CandyTheme.timeout,
      onClose: () => Navigator.pop(context),
      child: _popupBody(
        CandyHeader(
          art: const AssetGenImage(
            'assets/images/shop_stack.png',
          ).image(fit: BoxFit.contain),
          title: LocaleKeys.store_no_coin_title.tr(),
          body: LocaleKeys.store_no_coin_body.tr(args: ['$missing']),
        ),
        [
          CandyButton(
            label: LocaleKeys.store_confirm_cancel.tr(),
            style: AppPopupButtonStyle.secondary,
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
