part of 'app_popup.dart';

enum CandyTheme { pause, timeout, win }

/// Yazının çevresine koyu kontur.
List<Shadow> candyOutline(Color color) => [
  for (final x in [-1.2, 1.2])
    for (final y in [-1.1, 1.1]) Shadow(color: color, offset: Offset(x, y)),
  Shadow(color: color, offset: const Offset(0, 2.6), blurRadius: 1.2),
];

/// Tüm kart ve kapatma düğmesi kısa ekranlarda birlikte kayar.
class CandyCard extends StatelessWidget {
  const CandyCard({
    required this.theme,
    required this.child,
    this.onClose,
    super.key,
  });
  final CandyTheme theme;
  final Widget child;
  final VoidCallback? onClose;
  @override
  Widget build(BuildContext context) {
    final frame = switch (theme) {
      CandyTheme.pause => const [
        Color(0xFFEDFFFF),
        Color(0xFF67E6FF),
        Color(0xFF2378EE),
      ],
      CandyTheme.timeout => const [
        Color(0xFFFFE3DC),
        Color(0xFFFF7BA4),
        Color(0xFFC11B66),
      ],
      CandyTheme.win => const [
        Color(0xFFFFFFBD),
        Color(0xFFFFD435),
        Color(0xFFEC7C09),
      ],
    };
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 366),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 15),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(
                      color: const Color(0xFF26155D),
                      width: 2,
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: frame,
                      stops: const [0, .17, 1],
                    ),
                    boxShadow: [
                      const BoxShadow(
                        color: Color(0x74040528),
                        offset: Offset(0, 12),
                        blurRadius: 18,
                      ),
                      BoxShadow(
                        color: Color.lerp(
                          frame.last,
                          const Color(0xFF201250),
                          .4,
                        )!,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: const Color(0xFF282186),
                        width: 2,
                      ),
                      gradient: RadialGradient(
                        center: const Alignment(0, -.77),
                        radius: 1.23,
                        colors: theme == CandyTheme.win
                            ? const [
                                Color(0xFFAE63FF),
                                Color(0xFF6932DB),
                                Color(0xFF39249F),
                              ]
                            : const [
                                Color(0xFF418AFF),
                                Color(0xFF4041CF),
                                Color(0xFF28228C),
                              ],
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x64FFFFFF),
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: child,
                  ),
                ),
              ),
              if (onClose != null)
                Positioned(
                  top: 0,
                  right: 0,
                  child: CandyCloseButton(onTap: onClose!),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kırmızı yuvarlak kapatma düğmesi.
class CandyCloseButton extends StatelessWidget {
  const CandyCloseButton({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: LocaleKeys.common_close.tr(),
    child: AppPressable(
      onTap: onTap,
      scale: .91,
      child: Container(
        height: 46,
        width: 46,
        alignment: Alignment.center,
        decoration: candyJelly(
          const Color(0xFFFF3352),
          const Color(0xFFA00D39),
          24,
        ),
        child: Assets.icons.icPopupClose.svg(width: 21, height: 21),
      ),
    ),
  );
}

/// Parlak şeker görünümü (kart düğmeleri, ayarlar ekranı).
BoxDecoration candyJelly(Color color, Color base, double radius) =>
    BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: base, width: 1.8),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(color, Colors.white, .83)!,
          Color.lerp(color, Colors.white, .29)!,
          color,
          Color.lerp(color, base, .36)!,
          base,
        ],
        stops: const [0, .1, .47, .91, 1],
      ),
      boxShadow: [
        BoxShadow(color: base, offset: const Offset(0, 3)),
        const BoxShadow(
          color: Color(0x470F084C),
          offset: Offset(0, 6),
          blurRadius: 5,
        ),
      ],
    );

class CandyHeader extends StatelessWidget {
  const CandyHeader({
    required this.title,
    required this.art,
    required this.body,
    super.key,
  });
  final String title;
  final String body;
  final Widget art;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        height: 112,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: .73,
                    colors: [Color(0x66FFFBCC), Color(0x00FFFFFF)],
                  ),
                ),
              ),
            ),
            for (final sign in [-1, 1]) ...[
              Align(
                alignment: Alignment(sign * .64, -.53),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  size: 20,
                  color: Color(0xFFFFED9E),
                ),
              ),
              Align(
                alignment: Alignment(sign * .82, .38),
                child: const Icon(
                  Icons.star_rounded,
                  size: 12,
                  color: Colors.white70,
                ),
              ),
            ],
            Center(child: art),
          ],
        ),
      ),
      Text(
        title,
        textAlign: TextAlign.center,
        style: AppTextStyles.title24ExtraBold.copyWith(
          fontSize: 28,
          height: 1.14,
          fontWeight: FontWeight.w900,
          color: const Color(0xFFFFE352),
          shadows: candyOutline(const Color(0xFF8A390F)),
        ),
      ),
      const SizedBox(height: 9),
      Text(
        body,
        textAlign: TextAlign.center,
        style: AppTextStyles.body15Bold.copyWith(
          fontSize: 16,
          height: 1.23,
          color: Colors.white,
          shadows: const [
            Shadow(color: Color(0xFF251467), offset: Offset(0, 1.5)),
          ],
        ),
      ),
    ],
  );
}

class CandyButton extends StatelessWidget {
  const CandyButton({
    required this.label,
    required this.onTap,
    this.price,
    this.symbol,
    this.style = AppPopupButtonStyle.primary,
    super.key,
  });
  final String label;
  final VoidCallback onTap;
  final int? price;
  final IconData? symbol;
  final AppPopupButtonStyle style;
  @override
  Widget build(BuildContext context) {
    final (fill, base, icon) = switch (style) {
      AppPopupButtonStyle.game || AppPopupButtonStyle.green => (
        const Color(0xFF8AE007),
        const Color(0xFF27760C),
        Icons.play_arrow_rounded,
      ),
      AppPopupButtonStyle.danger => (
        const Color(0xFFFF4463),
        const Color(0xFFA40C38),
        Icons.logout_rounded,
      ),
      AppPopupButtonStyle.secondary => (
        const Color(0xFF9484FF),
        const Color(0xFF4931AA),
        Icons.arrow_back_rounded,
      ),
      _ => (
        const Color(0xFF14BCFF),
        const Color(0xFF075EB5),
        Icons.refresh_rounded,
      ),
    };
    return Semantics(
      button: true,
      child: AppPressable(
        onTap: onTap,
        scale: .94,
        child: Container(
          height: 54,
          width: double.infinity,
          padding: const EdgeInsets.all(3),
          decoration: candyJelly(fill, base, 19),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white38, width: 1.4),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                if (price == null)
                  Icon(
                    symbol ?? icon,
                    color: Colors.white,
                    size: 26,
                    shadows: [Shadow(color: base, offset: const Offset(0, 2))],
                  ),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: AppTextStyles.title24ExtraBold.copyWith(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        shadows: candyOutline(base),
                      ),
                    ),
                  ),
                ),
                if (price != null)
                  Container(
                    padding: const EdgeInsets.only(right: 7),
                    decoration: BoxDecoration(
                      color: const Color(0x550E4D04),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/images/shop_coin.png',
                          width: 29,
                          height: 29,
                        ),
                        Text(
                          '$price',
                          style: AppTextStyles.body15Bold.copyWith(
                            color: Colors.white,
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
