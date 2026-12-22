part of '../store_view.dart';

String _thousands(int n) =>
    n >= 1000 ? '${n ~/ 1000}.${(n % 1000).toString().padLeft(3, '0')}' : '$n';

AssetGenImage _boosterArt(BoosterType t) => switch (t) {
  BoosterType.freezeTime => const AssetGenImage(
    'assets/images/candy_freeze.png',
  ),
  BoosterType.magicWand => const AssetGenImage('assets/images/candy_wand.png'),
  BoosterType.colorBox => const AssetGenImage(
    'assets/images/candy_colorbox.png',
  ),
  _ => const AssetGenImage('assets/images/candy_hint.png'),
};

String _boosterName(BoosterType t) => switch (t) {
  BoosterType.freezeTime => LocaleKeys.store_freeze_name.tr(),
  BoosterType.magicWand => LocaleKeys.store_wand_name.tr(),
  BoosterType.colorBox => LocaleKeys.store_box_name.tr(),
  BoosterType.hint => LocaleKeys.store_hint_name.tr(),
  BoosterType.extraTime => '',
};

Widget _art(String id, double size) => Image.asset(
  'assets/images/$id.png',
  width: size,
  height: size,
  fit: BoxFit.contain,
);
Widget _word(
  String value,
  double size, {
  Color ink = Colors.white,
  Color edge = const Color(0xFF22205D),
}) => FittedBox(
  fit: BoxFit.scaleDown,
  child: Text(
    value,
    maxLines: 1,
    style: AppCleanText.heavy(size).copyWith(
      fontWeight: FontWeight.w900,
      color: ink,
      shadows: [
        for (final x in [-0.9, 0.9])
          for (final y in [-0.7, 1.0])
            Shadow(color: edge, offset: Offset(x, y)),
        Shadow(color: edge, offset: const Offset(0, 2.2), blurRadius: 1.2),
      ],
    ),
  ),
);
BoxDecoration _gloss(
  List<Color> colors,
  double radius,
  Color rim, {
  double border = 1.5,
}) => BoxDecoration(
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: rim, width: border),
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: colors,
  ),
  boxShadow: [
    BoxShadow(color: rim, offset: const Offset(0, 2)),
    const BoxShadow(
      color: Color(0x44091139),
      blurRadius: 5,
      offset: Offset(0, 3),
    ),
  ],
);

class _MarketHeader extends StatelessWidget {
  const _MarketHeader({required this.top, required this.coins});
  final double top;
  final int coins;
  @override
  Widget build(BuildContext context) => Container(
    height: top + 85,
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1834A3), Color(0xFF305DF6), Color(0xFF2886FF)],
      ),
      border: Border(bottom: BorderSide(color: Color(0xFFC1E9FF), width: 4)),
    ),
    child: Stack(
      children: [
        Positioned.fill(
          bottom: 56,
          child: Row(
            children: [
              for (var i = 0; i < 13; i++)
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(17),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: i.isEven
                            ? const [
                                Color(0xFF2794FE),
                                Color(0xFF49BFFF),
                                Color(0xFF2364CF),
                              ]
                            : const [
                                Color(0xFF1954CC),
                                Color(0xFF278BFC),
                                Color(0xFF204BBF),
                              ],
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x66082272),
                          offset: Offset(0, 3),
                          blurRadius: 3,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        Positioned(
          left: 9,
          right: 9,
          bottom: 6,
          height: 45,
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.only(right: 9),
                    decoration: _gloss(
                      const [Colors.white, Color(0xFFE2DEF3)],
                      15,
                      const Color(0xFF313895),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _art('shop_coin', 30),
                        Flexible(
                          child: FittedBox(
                            child: Text(
                              _thousands(coins),
                              style: AppCleanText.heavy(
                                16,
                              ).copyWith(color: const Color(0xFF643835)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 4,
                child: Center(
                  child: _word(
                    LocaleKeys.store_title.tr(),
                    30,
                    ink: const Color(0xFFFFDF37),
                    edge: const Color(0xFF863B0A),
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: LocaleKeys.store_close_label.tr(),
                    padding: EdgeInsets.zero,
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(RoutePaths.sectionSelect.path);
                      }
                    },
                    icon: Container(
                      width: 34,
                      height: 34,
                      decoration: _gloss(
                        const [
                          Color(0xFFFF7282),
                          Color(0xFFEE1037),
                          Color(0xFFC50025),
                        ],
                        18,
                        const Color(0xFF8C113A),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Üstten gelen ışık, iç kenar gölgesi ve dış çerçeve parlaması.
class _Bevel extends CustomPainter {
  const _Bevel(this.radius, this.rim);
  final double radius, rim;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final paint = Paint()..style = PaintingStyle.stroke;
    void edge(double inset, double width, Color top, Color base) {
      paint
        ..strokeWidth = width
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            top,
            top.withValues(alpha: 0.06),
            base.withValues(alpha: 0.08),
            base,
          ],
          stops: const [0, 0.22, 0.74, 1],
        ).createShader(rect);
      canvas.drawRRect(shape.deflate(inset), paint);
    }

    canvas.save();
    canvas.clipRRect(shape);
    edge(1, 2, const Color(0xCFFFFFFF), const Color(0x66210353));
    edge(rim + 0.6, 1.5, const Color(0x99170344), const Color(0x66FFFFFF));
    paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.1);
    edge(rim + 2, 4, const Color(0x92160543), const Color(0x4812013C));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Bevel old) => rim != old.rim || radius != old.radius;
}

class _Price extends StatelessWidget {
  const _Price(this.text, {this.coin = true, this.large = false});
  final String text;
  final bool coin, large;
  @override
  Widget build(BuildContext context) {
    final r = large
        ? 15.0
        : coin
        ? 9.0
        : 12.0;
    return Container(
      height: large
          ? 50
          : coin
          ? 31
          : 40,
      padding: const EdgeInsets.fromLTRB(3, 3, 3, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB7FB1A), Color(0xFF75C906), Color(0xFF398500)],
        ),
        border: Border.all(color: const Color(0xFF368105), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x7F190938),
            offset: Offset(0, 3),
            blurRadius: 4,
          ),
          BoxShadow(color: Color(0xFF276408), offset: Offset(0, 1.7)),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(r - 4),
          border: Border.all(color: const Color(0x75EFFF89), width: 1.2),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFD4FF4C),
              Color(0xFFA1EA03),
              Color(0xFF82D600),
              Color(0xFF6DC005),
            ],
            stops: [0, 0.14, 0.58, 1],
          ),
          boxShadow: const [BoxShadow(color: Color(0x7FB6FD16), blurRadius: 3)],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (coin) _art('shop_coin', 18),
            Flexible(
              child: _word(
                text,
                large
                    ? 19
                    : coin
                    ? 14
                    : 16,
                edge: const Color(0xFF39720B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BoosterOffer extends StatelessWidget {
  const _BoosterOffer({required this.booster, required this.onTap});
  final StoreBooster booster;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: AppPressable(
      onTap: onTap,
      child: CustomPaint(
        foregroundPainter: const _Bevel(15, 2),
        child: Container(
          padding: const EdgeInsets.fromLTRB(3, 6, 3, 5),
          decoration: _gloss(
            const [Color(0xFF6258FC), Color(0xFF3822B4)],
            15,
            const Color(0xFF418DFF),
            border: 2,
          ),
          child: Column(
            children: [
              _word(_boosterName(booster.type), 12),
              SizedBox(
                height: 61,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    _boosterArt(
                      booster.type,
                    ).image(width: 52, height: 52, fit: BoxFit.contain),
                    Positioned(
                      right: 0,
                      bottom: 1,
                      child: _word('×${booster.quantity}', 15),
                    ),
                  ],
                ),
              ),
              _Price('${booster.price}'),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CoinPack extends StatelessWidget {
  const _CoinPack({
    required this.index,
    required this.product,
    required this.price,
    required this.onTap,
  });
  final int index;
  final StoreProduct product;
  final String price;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 5),
      decoration: _gloss(
        const [Color(0xFFFFFEF7), Color(0xFFE2D2BE)],
        15,
        const Color(0xFFBA9C81),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 18,
            child: product.badge == null
                ? null
                : _word(
                    (product.badge == StoreBadge.bonus20
                            ? LocaleKeys.store_badge_bonus
                            : LocaleKeys.store_badge_best_short)
                        .tr(),
                    12,
                    ink: const Color(0xFFFFDD45),
                    edge: const Color(0xFF97390C),
                  ),
          ),
          _art(['shop_coin', 'shop_stack', 'shop_pile'][index], 68),
          _word(_thousands(product.coins), 19, edge: const Color(0xFF9C4606)),
          const SizedBox(height: 7),
          _Price(price, coin: false),
        ],
      ),
    ),
  );
}
