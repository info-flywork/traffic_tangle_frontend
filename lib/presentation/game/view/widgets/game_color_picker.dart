part of '../game_view.dart';

/// Dört renk göstergesi; Renk Kutusu seçim modunda dokunulabilir.
class GameColorPicker extends StatelessWidget {
  const GameColorPicker({
    required this.selectable,
    required this.onPick,
    super.key,
  });

  final bool selectable;
  final ValueChanged<CarColor> onPick;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      padding: EdgeInsets.symmetric(
        horizontal: selectable ? 12 : 16,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: ColorName.colorYellow1003,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: selectable ? 10 : 12,
        children: [
          for (final c in CarColor.values)
            _ColorDot(
              size: selectable ? 36 : 40,
              color: c,
              selectable: selectable,
              onPick: onPick,
            ),
        ],
      ),
    );
    if (!selectable) return pill;
    // Seçim modunda yanına açıklama hapı gelir (Figma game_board).
    // Figma PickerRow 110 px yüksek: hap 5 px aşağıda, ipucu hapı üstte (62).
    return SizedBox(
      height: 110,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Padding(padding: const EdgeInsets.only(top: 5), child: pill),
          const Expanded(child: _PickHint()),
        ],
      ),
    );
  }
}
