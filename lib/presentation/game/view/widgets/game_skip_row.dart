part of '../game_view.dart';

class GameSkipRow extends StatelessWidget {
  const GameSkipRow({required this.onSkip, super.key});

  final VoidCallback onSkip;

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
                color: ColorName.colorYellow100,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: ColorName.colorBorder, width: 2),
                boxShadow: const [
                  BoxShadow(color: ColorName.colorBorder, offset: Offset(0, 5)),
                ],
              ),
              child: Text(
                LocaleKeys.game_skip_button.tr(),
                style: AppTextStyles.title18ExtraBold.copyWith(
                  color: ColorName.colorOrange800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
