part of '../game_view.dart';

/// Tek renk göstergesi; seçim modunda dokunulabilir.
class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selectable,
    required this.onPick,
    this.size = 36,
  });

  final double size;

  final CarColor color;
  final bool selectable;
  final ValueChanged<CarColor> onPick;

  static Color _fill(CarColor c) => switch (c) {
    CarColor.red => ColorName.colorRed500,
    CarColor.blue => ColorName.colorBlue4002,
    CarColor.yellow => ColorName.colorYellow4002,
    CarColor.green => ColorName.colorGreen5002,
  };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: selectable,
      child: GestureDetector(
        onTap: selectable ? () => onPick(color) : null,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: _fill(color),
            shape: BoxShape.circle,
          ),
          foregroundDecoration: color == CarColor.blue && size > 36
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: ColorName.colorBlue500, width: 4),
                )
              : null,
        ),
      ),
    );
  }
}

/// Renk seçim modundaki açıklama hapı.
class _PickHint extends StatelessWidget {
  const _PickHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: ColorName.colorYellow1003,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Text(
        LocaleKeys.game_color_pick_hint.tr(),
        textAlign: TextAlign.center,
        style: AppTextStyles.caption13SemiBold.copyWith(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          height: 1.6,
          color: ColorName.colorOrange800,
        ),
      ),
    );
  }
}
