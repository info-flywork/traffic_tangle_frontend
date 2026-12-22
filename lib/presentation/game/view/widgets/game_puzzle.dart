part of '../game_view.dart';

class _PuzzleTip extends StatelessWidget {
  const _PuzzleTip({required this.rule, required this.state});
  final PuzzleRule rule;
  final GameReady state;
  @override
  Widget build(BuildContext context) {
    final session = state.session;
    final left = session.countdown;
    final collected = session.collectedGold.length;
    final (icon, label) = switch (rule.kind) {
      PuzzleKind.key => (
        Icons.key_rounded,
        state.snapshot.gates.firstWhere((g) => g.gate.id == rule.gate).isOpen
            ? 'Kilit açıldı!'
            : 'Kilidi açmak için anahtarlı otobüsü çıkar',
      ),
      PuzzleKind.gold => (
        Icons.monetization_on_rounded,
        'Altınların üzerinden geç   $collected / ${rule.cells.length}',
      ),
      PuzzleKind.signal => (
        Icons.traffic_rounded,
        'Her çıkışta ışık değişir. Yeşilde geç!',
      ),
      PuzzleKind.mystery => (
        Icons.question_mark_rounded,
        left == 0
            ? 'Gizemli otobüs ortaya çıktı!'
            : 'Bir otobüs çıkar, gizli rengi keşfet',
      ),
      PuzzleKind.barrier => (
        Icons.construction_rounded,
        left == 0
            ? 'Bariyer açıldı!'
            : 'Bariyeri açmak için $left otobüs çıkar',
      ),
      PuzzleKind.garage => (
        Icons.garage_rounded,
        left == 0 ? 'Garaj açıldı!' : 'Garajı açmak için $left otobüs çıkar',
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xDD263579),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0x99C2EEFF)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: const Color(0xFFFFDD50), size: 18),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PuzzleLayer extends StatelessWidget {
  const _PuzzleLayer({
    required this.rule,
    required this.state,
    required this.geo,
    required this.origin,
    required this.boardHeight,
  });
  final PuzzleRule rule;
  final GameReady state;
  final BoardGeometry geo;
  final Offset origin;
  final double boardHeight;
  @override
  Widget build(BuildContext context) {
    final left = state.session.countdown;
    final size = geo.cellSize;
    final widgets = <Widget>[];
    Offset center(Cell cell) =>
        origin + geo.cellOrigin(cell.$1, cell.$2) + Offset(size / 2, size / 2);
    void mark(
      Offset pos,
      double side,
      Widget? content, {
      bool shutter = false,
    }) {
      widgets.add(
        Positioned.fromRect(
          rect: Rect.fromCenter(center: pos, width: side, height: side),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            transitionBuilder: (child, a) => shutter
                ? ClipRect(
                    child: Align(
                      alignment: Alignment.topCenter,
                      heightFactor: 1,
                      child: SizeTransition(
                        sizeFactor: a,
                        alignment: Alignment.topCenter,
                        child: child,
                      ),
                    ),
                  )
                : ScaleTransition(scale: a, child: child),
            child: content == null
                ? null
                : SizedBox.square(
                    dimension: side,
                    child: FittedBox(
                      child: SizedBox.square(dimension: 44, child: content),
                    ),
                  ),
          ),
        ),
      );
    }

    Widget disc(Color color, IconData icon, {Color ink = Colors.white}) =>
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.6),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(color, Colors.white, .36)!,
                color,
                Color.lerp(color, Colors.black, .3)!,
              ],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0xAA071639),
                offset: Offset(0, 3),
                blurRadius: 3,
              ),
            ],
          ),
          child: Icon(icon, size: 31, color: ink),
        );
    final car = state.snapshot.cars.where((c) => c.id == rule.car).firstOrNull;
    if (rule.gate != null) {
      final g = state.snapshot.gates.firstWhere((g) => g.gate.id == rule.gate);
      final pos = _GateTile.rectOf(g.gate, geo, origin, boardHeight).center;
      if (rule.kind == PuzzleKind.key) {
        mark(
          pos,
          23,
          g.isLocked
              ? disc(
                  const Color(0xFFFFAB06),
                  Icons.lock_rounded,
                  ink: const Color(0xFF683514),
                )
              : null,
        );
        if (car != null && g.isLocked) {
          mark(
            center(car.body![car.body!.length ~/ 2]),
            size * .65,
            disc(
              const Color(0xFFFFC400),
              Icons.key_rounded,
              ink: const Color(0xFF753105),
            ),
          );
        }
      } else {
        mark(
          pos,
          23,
          g.isOpen
              ? disc(const Color(0xFF12BC4C), Icons.check_rounded)
              : disc(const Color(0xFFEE243B), Icons.remove_rounded),
        );
      }
    }
    if (rule.kind == PuzzleKind.gold) {
      final collected = state.session.collectedGold;
      for (final cell in rule.cells) {
        mark(
          center(cell),
          size * .64,
          collected.contains(cell)
              ? null
              : Image.asset('assets/images/shop_coin.png'),
        );
      }
    }
    if (rule.kind == PuzzleKind.mystery && car != null) {
      mark(
        center(car.body![car.body!.length ~/ 2]),
        size * .75,
        left > 0
            ? disc(const Color(0xFF913AFF), Icons.question_mark_rounded)
            : null,
      );
    }
    if (rule.kind == PuzzleKind.barrier) {
      for (final cell in rule.cells) {
        mark(
          center(cell),
          size,
          left == 0 ? null : _Barrier(count: left),
          shutter: true,
        );
      }
    }
    if (rule.kind == PuzzleKind.garage) {
      final cells = <Cell>{
        for (final id in [
          rule.car!,
          ?rule.secondCar,
        ])
          ...state.level.cars[id].body!,
      };
      final pitch = size + geo.gap;
      final start = center((0, 0)) - Offset(pitch / 2, pitch / 2);
      widgets.add(
        Positioned.fill(
          child: ValueListenableBuilder<bool>(
            valueListenable: _Bus3D.active,
            builder: (context, active, child) => Transform(
              alignment: Alignment.center,
              transform: active
                  ? BoardCamera.ground(boardHeight)
                  : Matrix4.identity(),
              child: child,
            ),
            child: TweenAnimationBuilder<double>(
              key: ValueKey('garage-door-${state.level.number}'),
              tween: Tween<double>(end: left > 0 ? 1.0 : 0.0),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 680),
              curve: Curves.easeInOutCubic,
              builder: (context, open, child) => open == 0
                  ? const SizedBox.shrink()
                  : CustomPaint(
                      key: const ValueKey('garage-shutter'),
                      painter: _GarageDoorPainter(
                        cells,
                        start,
                        pitch,
                        left,
                        open,
                      ),
                    ),
            ),
          ),
        ),
      );
    }
    return Stack(clipBehavior: Clip.none, children: widgets);
  }
}

class _Barrier extends StatelessWidget {
  const _Barrier({required this.count});
  final int count;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      border: Border.all(
        color: const Color(0xFFFFDF70),
        width: 2,
      ),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [Color(0xFFFFB324), Color(0xFFE34020)],
      ),
      boxShadow: const [
        BoxShadow(color: Color(0xFF111A4C), offset: Offset(0, 2)),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (var i = -2; i <= 2; i++)
            Transform.translate(
              offset: Offset(i * 14.0, 0),
              child: Transform.rotate(
                angle: .5,
                child: Container(width: 6, height: 55, color: Colors.white70),
              ),
            ),
          Container(
            width: 27,
            height: 27,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF241967),
              border: Border.all(color: const Color(0xFFFFD54F), width: 2),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                height: 1,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Kepenk lamelleri sabit yükseklikte kalır ve üst kasanın içine kayar.
class _GarageDoorPainter extends CustomPainter {
  const _GarageDoorPainter(
    this.cells,
    this.start,
    this.pitch,
    this.count,
    this.cover,
  );
  final Set<Cell> cells;
  final Offset start;
  final double pitch;
  final int count;
  final double cover;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(start.dx, start.dy);
    canvas.scale(pitch);
    final paint = Paint();
    final openings = Path();
    final headers = <Rect>[];
    final rails = <Rect>[];
    var badge = Offset.zero;
    var longest = 0;
    for (final (r, c) in cells) {
      final left = !cells.contains((r, c - 1));
      final right = !cells.contains((r, c + 1));
      final top = !cells.contains((r - 1, c));
      final bottom = !cells.contains((r + 1, c));
      if (left) {
        var end = c + 1;
        while (cells.contains((r, end))) {
          end++;
        }
        if (end - c > longest) {
          longest = end - c;
          badge = Offset((c + end) / 2, r + .53);
        }
      }
      openings.addRect(
        Rect.fromLTRB(
          c + (left ? 0.026 : 0.0),
          r + (top ? 0.028 : 0.0),
          c + 1 - (right ? 0.026 : 0.0),
          r + 1 - (bottom ? 0.028 : 0.0),
        ),
      );
      if (top &&
          !(cells.contains((r, c - 1)) && !cells.contains((r - 1, c - 1)))) {
        var end = c + 1;
        while (cells.contains((r, end)) && !cells.contains((r - 1, end))) {
          end++;
        }
        headers.add(Rect.fromLTRB(c + .018, r + .01, end - .018, r + .185));
      }
      if (left) rails.add(Rect.fromLTWH(c + .018, r.toDouble(), .092, 1));
      if (right) rails.add(Rect.fromLTWH(c + .89, r.toDouble(), .092, 1));
    }
    final bounds = openings.getBounds();
    final shift = (1 - cover) * bounds.height;
    void metal(
      Rect rect,
      double radius,
      List<Color> colors, {
      bool vertical = true,
    }) {
      paint.shader = ui.Gradient.linear(
        vertical ? rect.topCenter : rect.centerLeft,
        vertical ? rect.bottomCenter : rect.centerRight,
        colors,
        List.generate(colors.length, (i) => i / (colors.length - 1)),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(radius)),
        paint,
      );
    }

    canvas.save();
    canvas.clipPath(openings, doAntiAlias: false);
    final edge = bounds.bottom - shift;
    canvas.clipRect(Rect.fromLTRB(bounds.left, bounds.top, bounds.right, edge));
    canvas.drawColor(const Color(0xFF192453), BlendMode.srcOver);
    const height = .195;
    for (var y = edge - .11; y > bounds.top; y -= height) {
      metal(
        Rect.fromLTRB(bounds.left, y - height + .013, bounds.right, y),
        .009,
        const [
          Color(0xFF9CCFFF),
          Color(0xFF648DE2),
          Color(0xFF496BC0),
          Color(0xFF405AA6),
          Color(0xFF293F88),
        ],
      );
    }
    metal(
      Rect.fromLTRB(bounds.left, edge - .13, bounds.right, edge),
      .018,
      const [Color(0xFFFFEA8B), Color(0xFFFFB020), Color(0xFFAA5B14)],
    );
    canvas.restore();
    if (cover < .18) {
      canvas.saveLayer(
        bounds.inflate(.1),
        Paint()..color = Colors.white.withValues(alpha: cover / .18),
      );
    }
    for (final rail in rails) {
      metal(rail, 0, const [
        Color(0xFF19316F),
        Color(0xFF69BCFF),
        Color(0xFFB4EBFF),
        Color(0xFF3669BC),
        Color(0xFF1A2861),
      ], vertical: false);
    }
    for (final rect in headers) {
      metal(rect, .055, const [
        Color(0xFFDEFAFF),
        Color(0xFF65CFFF),
        Color(0xFF2988DD),
        Color(0xFF174898),
        Color(0xFF142455),
      ]);
      for (final x in [rect.left + .09, rect.right - .09]) {
        canvas.drawCircle(
          Offset(x, rect.center.dy),
          .041,
          Paint()..color = const Color(0xFF204487),
        );
        canvas.drawCircle(
          Offset(x, rect.center.dy - .006),
          .025,
          Paint()..color = const Color(0xFFE0FCFF),
        );
      }
    }
    if (cover < .18) canvas.restore();
    paint.shader = null;
    if (count > 0) {
      canvas.translate(badge.dx, badge.dy);
      canvas.drawCircle(
        const Offset(0, .035),
        .342,
        paint..color = const Color(0x99260D54),
      );
      paint.color = Colors.white;
      paint.shader = ui.Gradient.linear(
        const Offset(0, -.33),
        const Offset(0, .33),
        const [Color(0xFFFFF3A6), Color(0xFFFFAD12), Color(0xFFDE6811)],
        const [0, .5, 1],
      );
      canvas.drawCircle(Offset.zero, .33, paint);
      paint.shader = ui.Gradient.linear(
        const Offset(0, -.27),
        const Offset(0, .27),
        const [Color(0xFF6153C1), Color(0xFF231352)],
      );
      canvas.drawCircle(Offset.zero, .267, paint);
      canvas.scale(1 / pitch);
      final label = TextPainter(
        text: TextSpan(
          text: '$count',
          style: TextStyle(
            color: Colors.white,
            fontSize: pitch * .36,
            height: 1,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(-label.width / 2, -label.height / 2));
      label.dispose();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GarageDoorPainter old) =>
      old.count != count ||
      old.cover != cover ||
      old.start != start ||
      old.pitch != pitch ||
      old.cells.length != cells.length ||
      !old.cells.containsAll(cells);
}
