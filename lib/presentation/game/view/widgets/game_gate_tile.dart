part of '../game_view.dart';

/// Kapı: tahta kenarına ortalı konumlanır.
class _GateTile extends StatelessWidget {
  const _GateTile({
    required this.view,
    required this.geo,
    required this.origin,
    required this.boardHeight,
    required this.highlighted,
    this.warned = false,
  });

  final GateView view;
  final BoardGeometry geo;
  final Offset origin;
  final double boardHeight;
  final bool highlighted;
  final bool warned;

  @override
  Widget build(BuildContext context) {
    final gate = view.gate;
    final horizontal = gate.side.axis == CarAxis.vertical; // üst / alt kenar
    final w = horizontal ? geo.cellSize : GameBoardArea._gate;
    final h = horizontal ? GameBoardArea._gate : geo.cellSize;
    final cell = geo.cellOrigin(
      gate.side.axis == CarAxis.horizontal ? gate.index : 0,
      gate.side.axis == CarAxis.horizontal ? 0 : gate.index,
    );
    final cx = switch (gate.side) {
      GateSide.left => GameBoardArea._margin,
      GateSide.right => GameBoardArea._margin + GameBoardArea._boardWidth,
      _ => origin.dx + cell.dx + geo.cellSize / 2,
    };
    final cy = switch (gate.side) {
      GateSide.top => GameBoardArea._topMargin,
      GateSide.bottom => GameBoardArea._topMargin + boardHeight,
      _ => origin.dy + cell.dy + geo.cellSize / 2,
    };
    return Positioned(
      left: cx - w / 2,
      top: cy - h / 2,
      width: w,
      height: h,
      child: _GateSprite(
        view: view,
        width: w,
        height: h,
        highlighted: highlighted,
        warned: warned,
      ),
    );
  }
}

/// Kapı görseli: renginin yerel yönünden hedef kenara döner; kilit simgesi.
class _GateSprite extends StatelessWidget {
  const _GateSprite({
    required this.view,
    required this.width,
    required this.height,
    required this.highlighted,
    required this.warned,
  });

  final GateView view;
  final double width;
  final double height;
  final bool highlighted;
  final bool warned;

  /// Rengin yerel yönü ve SVG'si.
  static (GateSide, SvgGenImage) _nativeOf(CarColor color) => switch (color) {
    CarColor.red => (GateSide.right, Assets.icons.icGateRedRight),
    CarColor.blue => (GateSide.top, Assets.icons.icGateBlueTop),
    CarColor.yellow => (GateSide.left, Assets.icons.icGateYellowLeft),
    CarColor.green => (GateSide.bottom, Assets.icons.icGateGreenBottom),
  };

  @override
  Widget build(BuildContext context) {
    final gate = view.gate;
    const sides = [
      GateSide.top,
      GateSide.right,
      GateSide.bottom,
      GateSide.left,
    ];
    final (native, svg) = _nativeOf(gate.color);
    final turns = (sides.indexOf(gate.side) - sides.indexOf(native)) % 4;
    final native90 = turns.isOdd;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: highlighted
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: ColorName.colorYellow400, width: 3),
                )
              : const BoxDecoration(),
          child: RotatedBox(
            quarterTurns: turns,
            child: svg.svg(
              width: native90 ? height : width,
              height: native90 ? width : height,
              fit: BoxFit.fill,
            ),
          ),
        ),
        if (view.isLocked) Assets.icons.icLock.svg(width: 20, height: 20),
        if (warned) const _GateWarnBadge(),
      ],
    );
  }
}

/// Yanlış kapı uyarısı: kapının köşesinde küçük kilit rozeti.
class _GateWarnBadge extends StatelessWidget {
  const _GateWarnBadge();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: -8,
      top: -2,
      child: Container(
        width: 22,
        height: 18,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: ColorName.colorYellow4005,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: ColorName.colorWhite, width: 2),
        ),
        child: Assets.icons.icLock.svg(width: 14, height: 14),
      ),
    );
  }
}
