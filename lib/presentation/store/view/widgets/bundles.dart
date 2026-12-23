part of '../store_view.dart';

class _BundleTile extends StatelessWidget {
  const _BundleTile({
    required this.product,
    required this.price,
    required this.buy,
  });
  final StoreProduct product;
  final String? price;
  final VoidCallback buy;
  bool get preview => (price ?? '').isEmpty;

  void _open(BuildContext context) {
    if (!preview) {
      buy();
      return;
    }
    _showPopup<void>(
      context,
      (ctx) => CandyCard(
        theme: CandyTheme.win,
        onClose: () => Navigator.pop(ctx),
        child: _popupBody(
          CandyHeader(
            art: product.removeAds
                ? Assets.images.imgStoreNoads.image(fit: BoxFit.contain)
                : _art('shop_pile', 110),
            title: product.title.isEmpty
                ? '${_thousands(product.coins)} altın'
                : product.title,
            body: 'Önizleme · Bu ürün henüz satışta değil.',
          ),
          [
            CandyButton(
              label: 'Kapat',
              symbol: Icons.check_rounded,
              onTap: () => Navigator.pop(ctx),
            ),
          ],
          middle: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0x66200863),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final text in product.contents.split(' • '))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFFA9F444),
                          size: 19,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(text, style: AppCleanText.heavy(15)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ).ignore();
  }

  Widget _reward(String image, String value, {bool heart = false}) => Expanded(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 50,
          child: Stack(
            alignment: Alignment.center,
            children: [
              _art(image, 50),
              if (heart) _word('∞', 25, edge: const Color(0xFF981236)),
            ],
          ),
        ),
        if (heart)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: _gloss(
              const [Color(0xFF63D755), Color(0xFF1F9325)],
              7,
              const Color(0xFF106629),
            ),
            child: _word(value, 16),
          )
        else
          _word(value, 21, edge: const Color(0xFF703A23)),
      ],
    ),
  );

  Widget _button() => _Price(
    preview ? product.priceLabel : price!,
    coin: false,
    large: product.title.isNotEmpty,
  );
  @override
  Widget build(BuildContext context) {
    final p = product;
    final gold = p.title.isEmpty;
    final solo = p.coins == 0;
    final pink = p.unlimitedHours == 1;
    final colors = p.removeAds
        ? const [Color(0xFF726CFF), Color(0xFF502EFF), Color(0xFF4022D2)]
        : pink
        ? const [Color(0xFFFF7BD1), Color(0xFFE71D9B)]
        : const [Color(0xFFCF6BFF), Color(0xFF9823E7)];
    return Semantics(
      button: true,
      label: p.contents,
      child: AppPressable(
        onTap: () => _open(context),
        child: Padding(
          padding: EdgeInsets.only(bottom: gold ? 0 : 15),
          child: CustomPaint(
            foregroundPainter: _Bevel(gold ? 16 : 21, gold ? 1.5 : 6),
            child: Container(
              padding: EdgeInsets.all(gold ? 5 : 8),
              decoration: gold
                  ? _gloss(
                      const [Color(0xFFFFFEF7), Color(0xFFEFDFCA)],
                      16,
                      const Color(0xFFD08A31),
                    )
                  : _gloss(
                      colors,
                      21,
                      p.removeAds
                          ? const Color(0xFF378AFA)
                          : pink
                          ? const Color(0xFFED166B)
                          : const Color(0xFFFFC22B),
                      border: 6,
                    ),
              child: gold
                  ? Column(
                      children: [
                        _art(
                          p.coins < 5000 ? 'shop_stack' : 'shop_pile',
                          p.coins >= 25000 ? 79 : 68,
                        ),
                        _word(
                          _thousands(p.coins),
                          24,
                          edge: const Color(0xFFAA5006),
                        ),
                        const SizedBox(height: 7),
                        _button(),
                      ],
                    )
                  : Column(
                      children: [
                        if (!solo)
                          CustomPaint(
                            foregroundPainter: const _Bevel(14, 1.5),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 8,
                              ),
                              decoration: _gloss(
                                const [Color(0xFFFFFEFA), Color(0xFFEBDDD2)],
                                14,
                                const Color(0xFFAA817C),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: Column(
                                      children: [
                                        _art(
                                          p.coins < 6000
                                              ? 'shop_stack'
                                              : 'shop_pile',
                                          48,
                                        ),
                                        _word(
                                          _thousands(p.coins),
                                          22,
                                          edge: const Color(0xFF96470A),
                                        ),
                                        _word(
                                          '+${_thousands(p.bonus)}',
                                          18,
                                          ink: const Color(0xFFFFE757),
                                          edge: const Color(0xFF955010),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    flex: p.freezeTime > 0 ? 4 : 8,
                                    child: p.removeAds
                                        ? Assets.images.imgStoreNoads.image(
                                            height: 54,
                                            fit: BoxFit.contain,
                                          )
                                        : Row(
                                            children: [
                                              _reward(
                                                'shop_heart',
                                                '${p.unlimitedHours} sa',
                                                heart: true,
                                              ),
                                            ],
                                          ),
                                  ),
                                  if (p.freezeTime > 0)
                                    Expanded(
                                      flex: 11,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0x23804C64),
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            _reward(
                                              'candy_wand',
                                              '×${p.magicWand}',
                                            ),
                                            _reward(
                                              'candy_freeze',
                                              '×${p.freezeTime}',
                                            ),
                                            _reward(
                                              'candy_colorbox',
                                              '×${p.colorBox}',
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        if (!solo) const SizedBox(height: 8),
                        Row(
                          children: [
                            if (solo)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Assets.images.imgStoreNoads.image(
                                  height: 62,
                                  width: 62,
                                ),
                              ),
                            Expanded(
                              flex: 6,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                // Tek satıra sığmayan ad iki satıra bölünür;
                                // küçülmesin.
                                child: _word(
                                  p.title,
                                  solo ? 27 : 29,
                                  wrapWidth: solo ? 170 : null,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(flex: 4, child: _button()),
                          ],
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
