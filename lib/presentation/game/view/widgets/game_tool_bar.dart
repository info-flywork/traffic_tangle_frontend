part of '../game_view.dart';

/// Figma Boosters: 84 px karolar, 12 px aralık; Süreyi Dondur, Sihirli
/// Çubuk, Renk Kutusu belirli bölümde açılır, İpucu baştan açık.
class GameToolBar extends StatelessWidget {
  const GameToolBar({required this.state, super.key});

  final GameReady state;

  @override
  Widget build(BuildContext context) {
    // Figma Boosters: 4 eşit kart, 10 px aralık.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Expanded(child: _FreezeTool(state: state)),
        Expanded(child: _WandTool(state: state)),
        Expanded(child: _ColorBoxTool(state: state)),
        Expanded(child: _HintTool(state: state)),
      ],
    );
  }
}

/// Karonun alt hapı: kilitli bölüm, stok ya da coin fiyatı.
sealed class _BoosterPill {
  const _BoosterPill();
}

final class _StockPill extends _BoosterPill {
  const _StockPill(this.count);
  final int count;
}

/// Figma BoosterCard (Available / Selected / Empty): beyaz kart, 60 px
/// görsel, etiket ve sağ üstte sayı rozeti.
class _BoosterTile extends StatelessWidget {
  const _BoosterTile({
    required this.image,
    required this.label,
    required this.pill,
    required this.onTap,
    this.highlighted = false,
    this.dimmed = false,
    super.key,
  });

  final AssetGenImage image;
  final String label;
  final _BoosterPill pill;
  final VoidCallback? onTap;
  final bool highlighted;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final p = pill;
    final empty = p is _StockPill && p.count == 0;
    final selected = highlighted && !empty;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label.replaceAll('\n', ' '),
      child: AppPressable(
        onTap: onTap,
        child: SizedBox(
          height: 120,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: AnimatedContainer(
                  duration: AppMotion.fast,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: empty ? const Color(0xFFDBE0ED) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: selected
                        ? Border.all(color: const Color(0xFFFFC531), width: 3)
                        : null,
                    boxShadow: [
                      if (selected)
                        const BoxShadow(
                          color: Color(0xB3FFC733),
                          blurRadius: 16,
                        ),
                      BoxShadow(
                        color: selected
                            ? const Color(0xFFE0A014)
                            : empty
                            ? const Color(0xFFA0AAC0)
                            : const Color(0xFFC4CEE2),
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 6,
                    children: [
                      Opacity(
                        opacity: empty ? 0.4 : 1,
                        child: image.image(
                          width: 60,
                          height: 60,
                          fit: BoxFit.contain,
                        ),
                      ),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: AppTextStyles.body15Bold.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          height: 16 / 14,
                          color: empty
                              ? const Color(0xFF8E8E93)
                              : const Color(0xFF1C1C1E),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: -6,
                top: selected ? -9 : -6,
                child: _BoosterPillView(pill: p),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sağ üst rozet: stok sayısı (mavi), satın al "+" (yeşil) ya da kilit.
class _BoosterPillView extends StatelessWidget {
  const _BoosterPillView({required this.pill});

  final _BoosterPill pill;

  @override
  Widget build(BuildContext context) {
    final p = pill;
    final text = AppTextStyles.body15Bold.copyWith(
      color: Colors.white,
      fontSize: 14,
      fontWeight: FontWeight.w800,
      height: 1,
    );
    final (Color fill, Color shadow, Widget child) = switch (p) {
      _StockPill(:final count) when count > 0 => (
        const Color(0xFF2F7BEA),
        const Color(0xFF1B55B5),
        Text('$count', style: text),
      ),
      _ => (
        const Color(0xFF3CC23A),
        const Color(0xFF22901F),
        Text('+', style: text.copyWith(fontSize: 18)),
      ),
    };
    return Container(
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: 7),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [BoxShadow(color: shadow, offset: const Offset(0, 2))],
      ),
      child: child,
    );
  }
}
