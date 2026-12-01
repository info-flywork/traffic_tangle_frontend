part of '../game_view.dart';

/// Popup başlık + gövde metni (Figma Metin: 24 ExtraBold / 15 SemiBold).
class _TipTexts extends StatelessWidget {
  const _TipTexts({required this.band});

  final GameBand band;

  @override
  Widget build(BuildContext context) {
    final b = band;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          b.title,
          style: AppTextStyles.title22ExtraBold.copyWith(
            color: b.error ? const Color(0xFFD33A2D) : const Color(0xFF1E63D6),
            fontSize: 24,
            height: 28 / 24,
          ),
        ),
        if (b.body != null)
          Text(
            b.body!,
            style: AppTextStyles.body17SemiBold.copyWith(
              color: const Color(0xFF22304D),
              fontSize: 15,
              height: 20 / 15,
            ),
          ),
      ],
    );
  }
}

/// Sağdaki istatistik kutusu (Figma Stat): etiket + değer.
class _TipStep extends StatelessWidget {
  const _TipStep({required this.step});

  final String step;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
      decoration: BoxDecoration(
        color: ColorName.colorBlue400.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            LocaleKeys.game_step_label.tr(),
            style: AppTextStyles.caption13SemiBold.copyWith(
              color: const Color(0xFF6B7A99),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            step,
            style: AppTextStyles.title22ExtraBold.copyWith(
              color: const Color(0xFF1E63D6),
              fontSize: 20,
              height: 22 / 20,
            ),
          ),
        ],
      ),
    );
  }
}
