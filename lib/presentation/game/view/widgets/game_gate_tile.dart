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

  /// Kapının tahta yığınındaki dikdörtgeni (2D ve 3D aynı yeri kullanır).
  static Rect rectOf(
    Gate gate,
    BoardGeometry geo,
    Offset origin,
    double boardHeight,
  ) {
    final horizontal = gate.side.axis == CarAxis.vertical; // üst / alt kenar
    final w = horizontal ? geo.cellSize + 6 : GameBoardArea._gate;
    final h = horizontal ? GameBoardArea._gate : geo.cellSize + 6;
    final cell = geo.cellOrigin(
      gate.side.axis == CarAxis.horizontal ? gate.index : 0,
      gate.side.axis == CarAxis.horizontal ? 0 : gate.index,
    );
    final cx = switch (gate.side) {
      GateSide.left => GameBoardArea._margin - GameBoardArea._gateOut,
      GateSide.right =>
        GameBoardArea._margin +
            GameBoardArea._boardWidth +
            GameBoardArea._gateOut,
      _ => origin.dx + cell.dx + geo.cellSize / 2,
    };
    final cy = switch (gate.side) {
      GateSide.top => GameBoardArea._topMargin - GameBoardArea._gateOut,
      GateSide.bottom =>
        GameBoardArea._topMargin + boardHeight + GameBoardArea._gateOut,
      _ => origin.dy + cell.dy + geo.cellSize / 2,
    };
    return Rect.fromCenter(center: Offset(cx, cy), width: w, height: h);
  }

  @override
  Widget build(BuildContext context) {
    final r = rectOf(view.gate, geo, origin, boardHeight);
    final (w, h) = (r.width, r.height);
    final (cx, cy) = (r.center.dx, r.center.dy);
    return Positioned(
      left: cx - w / 2,
      top: cy - h / 2,
      width: w,
      height: h,
      child: ValueListenableBuilder<bool>(
        valueListenable: _Bus3D.active,
        builder: (_, _, _) => _GateSprite(
          view: view,
          width: w,
          height: h,
          highlighted: highlighted,
          warned: warned,
        ),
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
          // 3D etkinken kapı bloğu sahnede; burada yalnız vurgu / uyarı.
          child: _Bus3D.active.value
              ? SizedBox(width: width, height: height)
              : CustomPaint(
                  size: Size(width, height),
                  painter: _GatePainter(
                    color: gate.color,
                    side: gate.side,
                    locked: view.isLocked,
                  ),
                ),
        ),
        if (warned) const _GateWarnBadge(),
      ],
    );
  }
}

/// Kabarık 3D kapı bloğu: üstten aydınlık degrade, altta koyu kalınlık,
/// parlak şerit ve dışarıyı gösteren beyaz ok.
class _GatePainter extends CustomPainter {
  _GatePainter({required this.color, required this.side, required this.locked});

  final CarColor color;
  final GateSide side;
  final bool locked;

  @override
  void paint(Canvas canvas, Size size) {
    final (dark, base, light) = _SnakePainter._palette(color, frozen: false);
    // Kutu her zaman yukarıdan, hafif önden bakılmış gibi: üst yüz açık,
    // ekranın altına bakan ön yüz koyu (kalınlık). İç kenar tahtaya düz
    // yapışır, dış köşeler yuvarlak.
    final w = size.width;
    final h = size.height;
    final depth = math.min(w, h) * 0.3;
    final rr = Radius.circular(math.min(w, h) * 0.22);
    RRect box(Rect r) => RRect.fromRectAndCorners(
      r,
      topLeft: side == GateSide.bottom || side == GateSide.right
          ? Radius.zero
          : rr,
      topRight: side == GateSide.bottom || side == GateSide.left
          ? Radius.zero
          : rr,
      bottomLeft: side == GateSide.top || side == GateSide.right
          ? Radius.zero
          : rr,
      bottomRight: side == GateSide.top || side == GateSide.left
          ? Radius.zero
          : rr,
    );
    final whole = box(Offset.zero & size);
    final face = box(Rect.fromLTWH(0, 0, w, h - depth));
    canvas
      ..drawRRect(
        whole.shift(const Offset(0, 2)),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      )
      ..drawRRect(whole, Paint()..color = dark)
      ..drawRRect(
        face,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(base, light, 0.35)!, base],
          ).createShader(face.outerRect),
      );
    // Lucide ikonları (24×24, 2 px çizgi): ok = chevron-*, kilit = lock.
    // İkisi de aynı kutu boyunda çizilir; beyaz, koyu kenarlı.
    // Kapı kalınlığına göre sabit: yatay ve dikey kapılarda aynı boy.
    final iconSize = math.min(w, h) * 0.55;
    final k = iconSize / 24;
    final icon = Path();
    if (locked) {
      icon
        ..addRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 11, 18, 11),
            const Radius.circular(2),
          ),
        )
        ..moveTo(7, 11)
        ..lineTo(7, 7)
        ..arcToPoint(const Offset(17, 7), radius: const Radius.circular(5))
        ..lineTo(17, 11);
    } else {
      // chevron-down: m6 9 6 6 6-6; kenara göre döndürülür.
      icon
        ..moveTo(6, 9)
        ..lineTo(12, 15)
        ..lineTo(18, 9);
    }
    final turn = locked
        ? 0.0
        : switch (side) {
            GateSide.bottom => 0.0,
            GateSide.top => math.pi,
            GateSide.left => math.pi / 2,
            GateSide.right => -math.pi / 2,
          };
    final m = Matrix4.identity()
      ..translate(w / 2, (h - depth) / 2)
      ..rotateZ(turn)
      // Chevron 24'lük kutunun yalnız 12×6'sını kaplar; kilidin 18×20
      // görünür boyuna eşitlemek için 1.5× büyütülür.
      ..scale(locked ? k : k * 1.5, locked ? k : k * 1.5)
      ..translate(-12.0, -12.0);
    final path = icon.transform(m.storage);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(
        path,
        line
          ..color = dark
          ..strokeWidth = 2 * k + 3,
      )
      ..drawPath(
        path,
        line
          ..color = Colors.white
          ..strokeWidth = 2 * k,
      );
  }

  @override
  bool shouldRepaint(_GatePainter old) =>
      old.color != color || old.side != side || old.locked != locked;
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
