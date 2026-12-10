part of '../store_view.dart';

final List<AssetGenImage> _packArt = [
  Assets.images.imgStoreCoins1,
  Assets.images.imgStoreCoins2,
  Assets.images.imgStoreCoins3,
];

String _thousands(int n) =>
    n >= 1000 ? '${n ~/ 1000}.${(n % 1000).toString().padLeft(3, '0')}' : '$n';

AssetGenImage _boosterArt(BoosterType t) => switch (t) {
  BoosterType.freezeTime => Assets.images.imgBoostFreeze,
  BoosterType.magicWand => Assets.images.imgBoostWand,
  BoosterType.colorBox => Assets.images.imgBoostColorbox,
  _ => Assets.images.imgBoostHint,
};

String _boosterName(BoosterType t) => switch (t) {
  BoosterType.freezeTime => LocaleKeys.store_freeze_name.tr(),
  BoosterType.magicWand => LocaleKeys.store_wand_name.tr(),
  BoosterType.colorBox => LocaleKeys.store_box_name.tr(),
  BoosterType.hint => LocaleKeys.store_hint_name.tr(),
  BoosterType.extraTime => '',
};

/// Figma StoreItem: 80 px beyaz satır, 56 px görsel, başlık + açıklama,
/// sağda yeşil fiyat.
// Reklamları kaldır kartı gizliyken kullanılmıyor.
// ignore: unused_element
class _StoreItem extends StatelessWidget {
  const _StoreItem({
    required this.art,
    required this.title,
    required this.body,
    required this.price,
    required this.onTap,
  });

  final AssetGenImage art;
  final String title;
  final String body;
  final Widget price;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onTap: onTap,
      child: Container(
        height: 80,
        padding: const EdgeInsets.all(16),
        decoration: appCleanCardDecoration,
        child: Row(
          spacing: 14,
          children: [
            art.image(width: 56, height: 56),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 2,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    style: AppCleanText.heavy(
                      18,
                    ).copyWith(color: const Color(0xFF1C1C1E)),
                  ),
                  Text(
                    body,
                    maxLines: 1,
                    style: AppTextStyles.body15Bold.copyWith(
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF8E8E93),
                    ),
                  ),
                ],
              ),
            ),
            price,
          ],
        ),
      ),
    );
  }
}

/// Eşit genişlikte karolar (10 px aralık); rozetler üste taşar.
class _TileRow extends StatelessWidget {
  const _TileRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        spacing: 10,
        children: [for (final c in children) Expanded(child: c)],
      ),
    );
  }
}

/// Figma ShopTile: 146 px beyaz karo, 56 px görsel, etiket, altta fiyat;
/// sağ üstte mavi rozet.
class _ShopTile extends StatelessWidget {
  const _ShopTile({
    required this.art,
    required this.label,
    required this.price,
    required this.onTap,
    this.badge,
  });

  final AssetGenImage art;
  final String label;
  final String? badge;
  final Widget price;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onTap: onTap,
      child: SizedBox(
        height: 146,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFC4CEE2), offset: Offset(0, 5)),
                  ],
                ),
                child: Column(
                  spacing: 4,
                  children: [
                    art.image(width: 56, height: 56),
                    Expanded(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.clip,
                        style: AppCleanText.heavy(14).copyWith(
                          height: 16 / 14,
                          color: const Color(0xFF1C1C1E),
                        ),
                      ),
                    ),
                    SizedBox(width: double.infinity, child: price),
                  ],
                ),
              ),
            ),
            if (badge != null)
              Positioned(
                right: -6,
                top: -6,
                child: Container(
                  height: 28,
                  constraints: const BoxConstraints(minWidth: 28),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2F7BEA),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFF1B55B5), offset: Offset(0, 2)),
                    ],
                  ),
                  child: Text(badge!, style: AppCleanText.heavy(14)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Yeşil fiyat etiketi (₺ ya da coin).
class _PriceLabel extends StatelessWidget {
  const _PriceLabel({
    required this.text,
    this.coin = false,
    this.small = false,
  });

  final String text;
  final bool coin;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: small
          ? const EdgeInsets.fromLTRB(8, 5, 10, 5)
          : const EdgeInsets.fromLTRB(10, 10, 16, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF3CC23A),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF22901F),
            offset: Offset(0, small ? 3 : 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 4,
        children: [
          if (coin) Assets.images.imgCoin.image(width: 18, height: 18),
          Text(
            text,
            style: AppCleanText.heavy(small ? 15 : 16).copyWith(
              shadows: const [
                Shadow(color: Color(0x991A591A), offset: Offset(0, 1)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Can doldurma kartı: kalp, can durumu (sayı / geri sayım) ve coin fiyatı.
class _LivesStoreCard extends StatelessWidget {
  const _LivesStoreCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(color: Color(0xFFC4CEE2), offset: Offset(0, 5)),
          ],
        ),
        child: LivesBuilder(
          builder: (context, l) => Row(
            spacing: 12,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  Assets.images.imgHeart.image(width: 56, height: 56),
                  Text('${l.count}', style: AppCleanText.heavy(20)),
                ],
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      LocaleKeys.lives_store_label.tr(),
                      style: AppCleanText.heavy(
                        16,
                      ).copyWith(color: const Color(0xFF1C1C1E)),
                    ),
                    Text(
                      l.nextIn == null
                          ? LocaleKeys.lives_store_full.tr()
                          : LocaleKeys.lives_next_in.tr(
                              args: [formatLifeTimer(l.nextIn!)],
                            ),
                      style: AppCleanText.heavy(
                        13,
                      ).copyWith(color: const Color(0xFF6B7280)),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 110,
                child: _PriceLabel(
                  text: '${GameConfig.livesRefillPrice}',
                  coin: true,
                  small: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
