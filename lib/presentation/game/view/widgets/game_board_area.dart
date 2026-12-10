part of '../game_view.dart';

/// Tahta: çerçeve + hücreler + araçlar + kapılar (widget'larla; sıra tabanlı).
class GameBoardArea extends StatelessWidget {
  const GameBoardArea({required this.state, super.key});

  final GameReady state;

  static const double _margin = 20;
  static const double _vMargin = 20;
  static const double _topMargin = 20;
  static const double _inset = 12;
  static const double _boardWidth = 356;
  static const double _gate = 38;
  static final _trayDecoration = BoxDecoration(
    borderRadius: BorderRadius.circular(44),
    border: Border.all(color: Colors.white, width: 2),
    gradient: const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Colors.white, Color(0xFFE9E2D6)],
    ),
    boxShadow: const [
      BoxShadow(
        color: Color(0x40331F0D),
        offset: Offset(0, 16),
        blurRadius: 24,
      ),
      BoxShadow(color: Color(0xFF8C7354), offset: Offset(0, 8)),
    ],
  );

  /// Kapı, tahta kenarından dışarı bu kadar kayar: dış çerçevenin (tepsi
  /// kenarı) kalınlığının ortasına oturur.
  static const double _gateOut = 13;

  /// Delik hücrelerin çerçeveyle doldurulacak alanı (tahta koordinatı):
  /// hücre + aralık; kenardaysa tahta kenarına kadar uzar.
  static List<Rect> holeRects(
    List<(int, int)> holes,
    BoardGeometry geo,
    double boardHeight,
  ) => [
    for (final (r, c) in holes)
      () {
        final cell = (geo.cellOrigin(r, c) & Size.square(geo.cellSize))
            .shift(const Offset(_inset, _inset))
            .inflate(geo.gap / 2 + 0.5);
        return Rect.fromLTRB(
          c == 0 ? 0 : cell.left,
          r == 0 ? 0 : cell.top,
          c == geo.cols - 1 ? _boardWidth : cell.right,
          r == geo.rows - 1 ? boardHeight : cell.bottom,
        );
      }(),
  ];

  @override
  Widget build(BuildContext context) {
    final snap = state.snapshot;
    final geo = BoardGeometry.fit(
      rows: snap.rows,
      cols: snap.cols,
      width: _boardWidth - 2 * _inset,
      gap: 4,
    );
    final boardHeight = geo.size.height + 2 * _inset;
    // Figma BoardFrame: BoardArea çevresinde 9 px + 2 px beyaz kenarlı,
    // beyaz→bej degrade, 44 px köşeli tepsi.
    // 3D etkinken tepsi de sahnede çizilir (perspektifle uyumlu kenarlar).
    // 3D yüklenirken (pending) eski 2D tasarım bir an bile görünmesin.
    // Kenarda tamamen boş sütun/satır varsa dolu kısmın dış sınırı ekranın
    // ortasına gelsin.
    final holeSet = state.level.holes.toSet();
    int? minC, maxC, minR, maxR;
    for (var r = 0; r < snap.rows; r++) {
      for (var c = 0; c < snap.cols; c++) {
        if (holeSet.contains((r, c))) continue;
        minC = minC == null || c < minC ? c : minC;
        maxC = maxC == null || c > maxC ? c : maxC;
        minR = minR == null || r < minR ? r : minR;
        maxR = maxR == null || r > maxR ? r : maxR;
      }
    }
    final pitch = geo.cellSize + geo.gap;
    final shift = minC == null
        ? Offset.zero
        : Offset(
            ((snap.cols - 1 - maxC!) - minC) / 2 * pitch,
            ((snap.rows - 1 - maxR!) - minR!) / 2 * pitch,
          );
    return Transform.translate(
      offset: shift,
      child: _frame(geo, boardHeight, snap),
    );
  }

  Widget _frame(BoardGeometry geo, double boardHeight, GameSnapshot snap) {
    return ListenableBuilder(
      listenable: Listenable.merge([_Bus3D.active, _Bus3D.failed]),
      builder: (context, child) {
        final active = _Bus3D.active.value;
        final pending = _Bus3D.hidden;
        return Container(
          padding: EdgeInsets.all(active || pending ? 11 : 9),
          decoration: active || pending ? null : _trayDecoration,
          // Offstage kapalıyken katmansız çizer (golden'lar değişmez); açıkken
          // durum korunur, 3D sahne arka planda hazırlanır.
          child: SizedBox(
            width: _boardWidth + 2 * _margin,
            height: boardHeight + _topMargin + _vMargin,
            child: Offstage(offstage: pending, child: child),
          ),
        );
      },
      child: SizedBox(
        width: _boardWidth + 2 * _margin,
        height: boardHeight + _topMargin + _vMargin,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: _margin,
              top: _topMargin,
              child: ValueListenableBuilder<bool>(
                valueListenable: _Bus3D.active,
                // 3D etkinken kuyu ve beyaz kenar da sahnede çizilir.
                builder: (_, active, _) => active
                    ? SizedBox(width: _boardWidth, height: boardHeight)
                    : _BoardFrame(
                        width: _boardWidth,
                        height: boardHeight,
                        geo: geo,
                        inset: _inset,
                        holes: holeRects(state.level.holes, geo, boardHeight),
                        isCell: state.level.isCell,
                      ),
              ),
            ),
            // Araçlar 3D (flutter_scene + Rapier); dokunma 2D katmanda.
            Positioned(
              left: _margin - _Bus3DLayer.pad,
              top: _topMargin - _Bus3DLayer.pad,
              width: _boardWidth + 2 * _Bus3DLayer.pad,
              height: boardHeight + 2 * _Bus3DLayer.pad,
              child: _Bus3DLayer(
                key: ValueKey(state.level.number),
                width: _boardWidth,
                height: boardHeight,
                cell: geo.cellSize,
                levelKey: state.level.number,
                gates: [
                  for (final g in snap.gates)
                    (
                      rect: _GateTile.rectOf(
                        g.gate,
                        geo,
                        const Offset(_margin + _inset, _topMargin + _inset),
                        boardHeight,
                      ).shift(const Offset(-_margin, -_topMargin)),
                      color: g.gate.color,
                      side: g.gate.side,
                      locked: g.isLocked,
                    ),
                ],
                blocks: [
                  for (final (r, c) in state.level.blocks)
                    (geo.cellOrigin(r, c) & Size.square(geo.cellSize)).shift(
                      const Offset(_inset, _inset),
                    ),
                ],
                holes: holeRects(state.level.holes, geo, boardHeight),
                cells: [
                  for (var r = 0; r < geo.rows; r++)
                    for (var c = 0; c < geo.cols; c++)
                      if (state.level.isCell(r, c))
                        (geo.cellOrigin(r, c) & Size.square(geo.cellSize))
                            .shift(
                              const Offset(_inset, _inset),
                            ),
                ],
              ),
            ),
            ..._layers(snap, geo, boardHeight),
          ],
        ),
      ),
    );
  }

  List<Widget> _layers(
    GameSnapshot snap,
    BoardGeometry geo,
    double boardHeight,
  ) {
    const origin = Offset(_margin + _inset, _topMargin + _inset);
    final hint = state.tutorialHint ?? snap.hint;
    // Figma öğretici karesinde araç / kapı vurgusu yok; yalnız el + ok var.
    final highlight = state.isTutorial ? null : hint;
    final notice = state.notice;
    final warnGate = notice?.kind == GameNoticeKind.wrongGate
        ? notice?.gate
        : null;
    final wrongCarId = warnGate == null
        ? null
        : _WrongCar(
            gate: warnGate,
            color: notice!.color,
            cars: snap.cars,
          ).find();
    return [
      for (final g in snap.gates)
        _GateTile(
          view: g,
          geo: geo,
          origin: origin,
          boardHeight: boardHeight,
          highlighted: highlight?.gate?.id == g.gate.id,
          warned: warnGate?.id == g.gate.id,
        ),
      // Araçlar tahta çerçevesine kırpılır: çıkışta kapının üstüne taşmaz,
      // tünele giriyormuş gibi kenarda kaybolur.
      Positioned(
        left: _margin,
        top: _topMargin,
        width: _boardWidth,
        height: boardHeight,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (final (r, c) in state.level.blocks)
                Positioned.fromRect(
                  rect: (geo.cellOrigin(r, c) & Size.square(geo.cellSize))
                      .shift(const Offset(_inset, _inset)),
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _Bus3D.active,
                    builder: (_, on, _) => on
                        ? const SizedBox.shrink()
                        : Assets.icons.icBoardObstacle.svg(fit: BoxFit.fill),
                  ),
                ),
              for (final car in snap.cars)
                _BoardCar(
                  key: ValueKey(car.id),
                  car: car,
                  geo: geo,
                  origin: const Offset(_inset, _inset),
                  state: state,
                  hint: highlight,
                  shakeToken: car.id == wrongCarId ? notice : null,
                ),
            ],
          ),
        ),
      ),
      Positioned.fill(
        child: _ExitFxLayer(
          blocks: state.level.blocks,
          holes: state.level.holes,
          cars: snap.cars,
          gates: snap.gates,
          geo: geo,
          boardHeight: boardHeight,
        ),
      ),
      if (state.tutorialHint != null)
        _TutorialArrow(
          hint: state.tutorialHint!,
          cars: snap.cars,
          geo: geo,
          origin: origin,
        ),
      if (hint != null)
        _BoardHand(hint: hint, cars: snap.cars, geo: geo, origin: origin),
    ];
  }
}

class _BoardFrame extends StatelessWidget {
  const _BoardFrame({
    required this.width,
    required this.height,
    required this.geo,
    required this.inset,
    this.holes = const [],
    this.isCell,
  });

  final double width;
  final double height;
  final BoardGeometry geo;
  final double inset;
  final List<Rect> holes;
  final bool Function(int r, int c)? isCell;

  @override
  Widget build(BuildContext context) {
    // Kabarık beyaz çerçeve içinde koyu lacivert kuyu; hücreler hafif
    // çukur (üstte iç gölge, altta ışık) — parlak araçlar öne çıkar.
    return RepaintBoundary(
      child: SizedBox(
        width: width,
        height: height,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white, width: 4),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF2A2D63), Color(0xFF3A3F86)],
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x404A2C17),
                  offset: Offset(0, 8),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Stack(
              children: [
                // 3D etkinken hücreler sahnede (otobüslerle aynı perspektif).
                for (var r = 0; r < geo.rows; r++)
                  for (var c = 0; c < geo.cols; c++)
                    if (!_Bus3D.active.value && (isCell?.call(r, c) ?? true))
                      Positioned(
                        left: inset + geo.cellOrigin(r, c).dx,
                        top: inset + geo.cellOrigin(r, c).dy,
                        width: geo.cellSize,
                        height: geo.cellSize,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            // Çukur hücre: üstte koyu iç kenar, altta ışık.
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: [0, 0.08, 0.92, 1],
                              colors: [
                                Color(0xFF2B2F68),
                                Color(0xFF3F4590),
                                Color(0xFF4D53A3),
                                Color(0xFF6268BC),
                              ],
                            ),
                          ),
                        ),
                      ),
                // Kuyunun üst kenarında iç gölge: tahta çukur görünür.
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 18,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.35),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Delikler: beyaz çerçeve içeri girer (tahta dikdörtgen değil).
                for (final h in holes)
                  Positioned.fromRect(
                    rect: h,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sürüklenebilir araç: kendi ekseninde kayar, bırakınca hücreye oturur.
class _GameCarTile extends StatefulWidget {
  const _GameCarTile({
    required this.car,
    required this.geo,
    required this.origin,
    required this.session,
    required this.enabled,
    required this.wandMode,
    required this.highlighted,
    required this.onDragStart,
    required this.onDrop,
    required this.onWand,
    required this.onBump,
  });

  final CarView car;
  final BoardGeometry geo;
  final Offset origin;
  final GameSession session;
  final bool enabled;
  final bool wandMode;
  final bool highlighted;
  final VoidCallback onDragStart;
  final ValueChanged<int> onDrop;
  final VoidCallback onWand;
  final VoidCallback onBump;

  @override
  State<_GameCarTile> createState() => _GameCarTileState();
}

class _GameCarTileState extends State<_GameCarTile>
    with TickerProviderStateMixin {
  double _drag = 0;

  /// Yolu kapalı araca dokununca: öne atılır, çarpar, geri seker.
  late final AnimationController _bump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  double _bumpReach = 0;
  bool _bumpHit = false;
  bool _dragging = false;
  double _finger = 0;

  /// Bırakıldıktan sonra motor hamleyi reddettiyse (konum değişmedi)
  /// araç geri döner.
  late final AnimationController _settle;

  @override
  void initState() {
    super.initState();
    _settle = AnimationController(vsync: this, duration: AppMotion.slow)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && _drag != 0 && mounted) {
          setState(() => _drag = 0);
        }
      });
  }

  @override
  void dispose() {
    _bump.dispose();
    _settle.dispose();
    super.dispose();
  }

  bool get _horizontal => widget.car.axis == CarAxis.horizontal;

  @override
  void didUpdateWidget(_GameCarTile old) {
    super.didUpdateWidget(old);
    if (old.car.row != widget.car.row || old.car.col != widget.car.col) {
      _drag = 0; // motor konumu güncelledi; hedef piksel aynı kalır
    }
  }

  void _start(DragStartDetails _) {
    _finger = 0;
    widget.onDragStart();
    setState(() => _dragging = true);
  }

  void _update(DragUpdateDetails d) {
    final s = widget.session;
    final id = widget.car.id;
    // Parmak yolu pan eşiğini (kPanSlop) de içerir; araç eşiğin ötesini izler
    // (başlangıçta parmağa sıçramaz).
    _finger += widget.geo.axisDelta(widget.car.axis, d.delta);
    final past = math.max(0.0, _finger.abs() - kPanSlop) * _finger.sign;
    setState(() {
      _drag = widget.geo.clampDrag(past, s.limitOf(id, -1), s.limitOf(id, 1));
    });
  }

  void _end(DragEndDetails _) {
    final cells = widget.geo.cellsFor(_drag);
    setState(() {
      _dragging = false;
      _drag = cells * widget.geo.pitch;
    });
    if (cells != 0) widget.onDrop(cells);
    _settle.forward(from: 0);
  }

  /// Dokununca araç, yolu açık olan kapıya doğru sürer (önce kendi
  /// rengindeki kapı). Kapıya ulaşan yol yoksa yerinde kalır.
  void _tapExit() {
    final s = widget.session;
    final id = widget.car.id;
    int? best;
    for (final dir in const [-1, 1]) {
      final limit = s.limitOf(id, dir);
      final gate = limit.gate;
      if (gate == null) continue;
      final cells = dir * (limit.free + 1);
      if (gate.color == widget.car.color) {
        best = cells;
        break;
      }
      best ??= cells;
    }
    widget.onDragStart();
    if (best != null) {
      widget.onDrop(best);
      return;
    }
    // Kapıya yol yok: boş yönde (eşitse ileri) öndeki araca kadar atıl.
    final back = s.limitOf(id, -1).free;
    final fwd = s.limitOf(id, 1).free;
    final dir = back > fwd ? -1 : 1;
    final free = dir < 0 ? back : fwd;
    _bumpReach = dir * (free * widget.geo.pitch + 5);
    _bumpHit = false;
    _bump.forward(from: 0);
  }

  /// İlk %40 hızlanarak öne, sonra yaylanarak geri.
  double get _bumpOffset {
    final t = _bump.value;
    if (t == 0 || t == 1) return 0;
    if (t < 0.4) return _bumpReach * Curves.easeIn.transform(t / 0.4);
    if (!_bumpHit) {
      _bumpHit = true;
      widget.onBump();
    }
    final k = (t - 0.4) / 0.6;
    return _bumpReach * (1 - Curves.elasticOut.transform(k));
  }

  @override
  Widget build(BuildContext context) {
    final car = widget.car;
    final rect = widget.geo.carRect(car).shift(widget.origin);
    final dx = _horizontal ? _drag : 0.0;
    final dy = _horizontal ? 0.0 : _drag;
    final w = rect.width - 4;
    final h = rect.height - 4;
    final image = _CarSprite(car: car, width: w, height: h);
    return AnimatedPositioned(
      duration: _dragging ? Duration.zero : AppMotion.fast,
      curve: AppMotion.standard,
      left: rect.left + dx,
      top: rect.top + dy,
      width: rect.width,
      height: rect.height,
      child: AnimatedBuilder(
        animation: _bump,
        builder: (context, child) {
          final o = _bumpOffset;
          return Transform.translate(
            offset: _horizontal ? Offset(o, 0) : Offset(0, o),
            child: child,
          );
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.wandMode
              ? widget.onWand
              : widget.enabled
              ? _tapExit
              : null,
          onPanStart: widget.enabled ? _start : null,
          onPanUpdate: widget.enabled ? _update : null,
          onPanEnd: widget.enabled ? _end : null,
          child: _CarOverlay(
            car: car,
            highlighted: widget.highlighted,
            wandMode: widget.wandMode,
            image: image,
          ),
        ),
      ),
    );
  }
}

/// El işaretçisi: aracı ipucunun gösterdiği yöne doğru sürükler (döngü).
class _HandPointer extends StatefulWidget {
  const _HandPointer({
    required this.rect,
    required this.hint,
    required this.pitch,
    super.key,
  });

  final Rect rect;
  final GameHint hint;
  final double pitch;

  @override
  State<_HandPointer> createState() => _HandPointerState();
}

class _HandPointerState extends State<_HandPointer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.slow * 4,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Hareketi azalt açıksa el sabit kalır.
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Offset get _direction => switch (widget.hint.direction) {
    HintDirection.left => const Offset(-1, 0),
    HintDirection.right => const Offset(1, 0),
    HintDirection.up => const Offset(0, -1),
    HintDirection.down => const Offset(0, 1),
  };

  @override
  Widget build(BuildContext context) {
    final r = widget.rect;
    final travel = widget.hint.cells * widget.pitch;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(
          (_controller.value * 1.25).clamp(0.0, 1.0),
        );
        final shift = _direction * (travel * t);
        return Positioned(
          left: r.left + 8 + shift.dx,
          top: r.top + (r.height - 72) / 2 + 29 + shift.dy,
          width: 72,
          height: 72,
          child: IgnorePointer(child: child),
        );
      },
      child: Assets.images.imgHandpointer.image(
        width: 72,
        height: 72,
        fit: BoxFit.contain,
      ),
    );
  }
}

/// Öğretici: aracın gideceği yolu gösteren iki başlı kesik çizgili ok.
class _TutorialArrow extends StatelessWidget {
  const _TutorialArrow({
    required this.hint,
    required this.cars,
    required this.geo,
    required this.origin,
  });

  final GameHint hint;
  final List<CarView> cars;
  final BoardGeometry geo;
  final Offset origin;

  static const double _head = 18;
  static const double _stroke = 5;

  @override
  Widget build(BuildContext context) {
    for (final car in cars) {
      if (car.id != hint.car) continue;
      final r = _hintRect(geo, car).shift(origin);
      final length = hint.cells * geo.pitch - 18;
      // Tek hücrelik kısa yolda ok sıkışıp çarpı gibi görünür; el yeter.
      if (length < 3 * _head) return const SizedBox.shrink();
      final (Rect box, bool vertical) = switch (hint.direction) {
        HintDirection.right => (
          Rect.fromLTWH(r.right + 4, r.center.dy - _head, length, 2 * _head),
          false,
        ),
        HintDirection.left => (
          Rect.fromLTWH(
            r.left - 4 - length,
            r.center.dy - _head,
            length,
            2 * _head,
          ),
          false,
        ),
        HintDirection.down => (
          Rect.fromLTWH(r.center.dx - _head, r.bottom + 4, 2 * _head, length),
          true,
        ),
        HintDirection.up => (
          Rect.fromLTWH(
            r.center.dx - _head,
            r.top - 4 - length,
            2 * _head,
            length,
          ),
          true,
        ),
      };
      return Positioned.fromRect(
        rect: box,
        child: IgnorePointer(
          // Ok çizilmez; öğreticide yalnız parmak hareketi görünür.
          child: vertical ? const SizedBox.shrink() : const SizedBox.shrink(),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter({required this.vertical});

  final bool vertical;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ColorName.colorBlack
      ..style = PaintingStyle.stroke
      ..strokeWidth = _TutorialArrow._stroke + 1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final length = vertical ? size.height : size.width;
    const half = _TutorialArrow._head;
    const depth = half * 0.95;
    const mid = half;
    canvas
      ..save()
      ..translate(vertical ? size.width : 0, 0);
    if (vertical) canvas.rotate(math.pi / 2);
    final head = Path()
      ..moveTo(depth, mid - half + 2)
      ..lineTo(0, mid)
      ..lineTo(depth, mid + half - 2)
      ..moveTo(length - depth, mid - half + 2)
      ..lineTo(length, mid)
      ..lineTo(length - depth, mid + half - 2);
    canvas.drawPath(head, paint);
    final line = Paint()
      ..color = ColorName.colorBlack
      ..strokeWidth = _TutorialArrow._stroke;
    for (var x = half - 2; x < length - half; x += 18) {
      final end = math.min(x + 9, length - half + 2);
      canvas.drawLine(Offset(x, mid), Offset(end, mid), line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.vertical != vertical;
}

/// Yanlış kapı bandı: kapının hattındaki, bandın renginde kapıya en yakın
/// araç bulunur; o araç titreyerek uyarır.
class _WrongCar {
  const _WrongCar({
    required this.gate,
    required this.color,
    required this.cars,
  });

  final Gate gate;
  final CarColor? color;
  final List<CarView> cars;

  int? find() {
    final onLine = [
      for (final c in cars)
        if (c.color == color && _touchesLine(c)) c,
    ];
    if (onLine.isEmpty) return null;
    onLine.sort((a, b) => _distance(a).compareTo(_distance(b)));
    return onLine.first.id;
  }

  bool _touchesLine(CarView c) {
    final horizontalGate = gate.side.axis == CarAxis.horizontal;
    return horizontalGate
        ? c.row == gate.index ||
              (c.axis == CarAxis.vertical &&
                  gate.index >= c.row &&
                  gate.index < c.row + c.length)
        : c.col == gate.index ||
              (c.axis == CarAxis.horizontal &&
                  gate.index >= c.col &&
                  gate.index < c.col + c.length);
  }

  int _distance(CarView c) => switch (gate.side) {
    GateSide.left => c.col,
    GateSide.top => c.row,
    GateSide.right => -c.col,
    GateSide.bottom => -c.row,
  };
}

/// [token] her değiştiğinde çocuğunu kısa bir süre yatay titretir.
class _ShakeOnToken extends StatefulWidget {
  const _ShakeOnToken({required this.token, required this.child});

  final Object? token;
  final Widget child;

  @override
  State<_ShakeOnToken> createState() => _ShakeOnTokenState();
}

class _ShakeOnTokenState extends State<_ShakeOnToken>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  @override
  void initState() {
    super.initState();
    if (widget.token != null) _c.forward(from: 0);
  }

  @override
  void didUpdateWidget(_ShakeOnToken old) {
    super.didUpdateWidget(old);
    if (widget.token != null && !identical(widget.token, old.token)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // Araç karoları Positioned döndürdüğü için tahta boyunda kendi Stack'ine
  // sarılır; yalnız bu katman kaydırılır.
  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: AnimatedBuilder(
      animation: _c,
      child: Stack(clipBehavior: Clip.none, children: [widget.child]),
      builder: (context, child) {
        final t = _c.value;
        final dx = math.sin(t * math.pi * 8) * 7 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    ),
  );
}
