import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';
import 'package:traffic_tangle/core/widgets/app_pressable.dart';
import 'package:traffic_tangle/generated/assets.gen.dart';
import 'package:traffic_tangle/generated/locale_keys.g.dart';

// Figma Redesign – Clean · 06 Popups ortak kiti.

/// Figma Card: 366 px beyaz, 28 px köşe, alt gölge + taban çizgisi.
class AppPopupCard extends StatelessWidget {
  const AppPopupCard({required this.child, this.onClose, super.key});

  final Widget child;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 366),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x4D000000),
                  offset: Offset(0, 20),
                  blurRadius: 40,
                ),
                BoxShadow(color: Color(0xFFC4CEE2), offset: Offset(0, 6)),
              ],
            ),
            child: child,
          ),
          if (onClose != null)
            Positioned(
              right: -10,
              top: -10,
              child: AppPopupClose(onTap: onClose!),
            ),
        ],
      ),
    );
  }
}

/// Figma CloseButton: 40 px kırmızı daire, 3 px beyaz kenar.
class AppPopupClose extends StatelessWidget {
  const AppPopupClose({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: LocaleKeys.common_close.tr(),
      child: AppPressable(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFE8463A),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [
              BoxShadow(color: Color(0xFFB02A20), offset: Offset(0, 3)),
            ],
          ),
          child: Assets.icons.icPopupClose.svg(width: 20, height: 20),
        ),
      ),
    );
  }
}

/// Figma ModalHeader: 120 px görsel, 28 px başlık, 16 px gri açıklama.
class AppPopupHeader extends StatelessWidget {
  const AppPopupHeader({
    required this.title,
    this.art,
    this.body,
    super.key,
  });

  final Widget? art;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (art != null) SizedBox.square(dimension: 120, child: art),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTextStyles.title24ExtraBold.copyWith(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            height: 1.15,
            color: const Color(0xFF1C1C1E),
          ),
        ),
        if (body != null)
          Text(
            body!,
            textAlign: TextAlign.center,
            style: AppTextStyles.body15Bold.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              height: 22 / 16,
              color: const Color(0xFF8E8E93),
            ),
          ),
      ],
    );
  }
}

enum AppPopupButtonStyle { game, primary, secondary, green, danger }

/// Figma Button (Primary / Secondary / Game / Green / Danger): 56 px,
/// 18 px köşe, 5 px taban gölgesi; isteğe bağlı coin fiyat hapı.
class AppPopupButton extends StatelessWidget {
  const AppPopupButton({
    required this.label,
    required this.onTap,
    this.style = AppPopupButtonStyle.primary,
    this.price,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final AppPopupButtonStyle style;
  final int? price;

  @override
  Widget build(BuildContext context) {
    final (fill, base, textColor) = switch (style) {
      AppPopupButtonStyle.game => (
        const Color(0xFFFFC531),
        const Color(0xFFD98C0D),
        Colors.white,
      ),
      AppPopupButtonStyle.primary => (
        const Color(0xFF2F7BEA),
        const Color(0xFF1B55B5),
        Colors.white,
      ),
      AppPopupButtonStyle.secondary => (
        Colors.white,
        const Color(0xFFC4CEE2),
        const Color(0xFF2F7BEA),
      ),
      AppPopupButtonStyle.green => (
        const Color(0xFF3CC23A),
        const Color(0xFF22901F),
        Colors.white,
      ),
      AppPopupButtonStyle.danger => (
        const Color(0xFFE8463A),
        const Color(0xFFB02A20),
        Colors.white,
      ),
    };
    final game = style == AppPopupButtonStyle.game;
    return Semantics(
      button: true,
      label: label,
      child: AppPressable(
        onTap: onTap,
        child: Container(
          height: 56,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(18),
            border: style == AppPopupButtonStyle.secondary
                ? Border.all(color: const Color(0xFFE9E9EE), width: 1.5)
                : null,
            boxShadow: [
              if (game)
                const BoxShadow(
                  color: Color(0x33000000),
                  offset: Offset(0, 10),
                  blurRadius: 16,
                ),
              BoxShadow(color: base, offset: const Offset(0, 5)),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 10,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.title24ExtraBold.copyWith(
                    fontSize: game ? 24 : 20,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    color: textColor,
                    shadows: game
                        ? const [
                            Shadow(
                              color: Color(0x40000000),
                              offset: Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
              if (price != null) AppPriceChip(price: price!),
            ],
          ),
        ),
      ),
    );
  }
}

/// Buton içi fiyat hapı: %18 siyah zemin, coin + rakam.
class AppPriceChip extends StatelessWidget {
  const AppPriceChip({required this.price, super.key});

  final int price;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 3, 10, 3),
      decoration: BoxDecoration(
        color: const Color(0x2E000000),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Assets.images.imgCoin.image(width: 22, height: 22),
          Text(
            '$price',
            style: AppTextStyles.body15Bold.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.1,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
