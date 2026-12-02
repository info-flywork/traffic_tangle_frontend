part of '../game_view.dart';

class GameSkipRow extends StatelessWidget {
  const GameSkipRow({required this.onSkip, this.last = false, super.key});

  final VoidCallback onSkip;

  /// Son adımda yeşil Hadi oynayalım düğmesi.
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        button: true,
        child: GestureDetector(
          onTap: onSkip,
          behavior: HitTestBehavior.opaque,
          child: IntrinsicWidth(
            child: Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.fromLTRB(22, 2, 22, 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: last
                    ? const Color(0xFF3CC23A)
                    : ColorName.colorYellow100,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: last ? const Color(0xFF25922A) : ColorName.colorBorder,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: last
                        ? const Color(0xFF25922A)
                        : ColorName.colorBorder,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Text(
                last
                    ? 'game.tutorial_play'.tr()
                    : LocaleKeys.game_skip_button.tr(),
                style: AppTextStyles.title18ExtraBold.copyWith(
                  color: last ? Colors.white : ColorName.colorOrange800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
