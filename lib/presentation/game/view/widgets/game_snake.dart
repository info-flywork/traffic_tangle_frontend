part of '../game_view.dart';

/// Yılan otobüs (görselsiz çizim): gövde hücre merkezlerinden geçen kalın,
/// yuvarlak uçlu renkli bir şerit; vagon araları, üstte parlaklık, başta
/// ön cam + farlar, kuyrukta stop lambaları.
///
/// Parmakla sürüklenir: dokunulan uca yakın uç tutulur, parmağın girdiği
/// komşu kutuya o uç girer ve gövde arkadan gelir (yılan gibi). Kenardaki
/// uç tahtanın dışına çekilince kapıdan çıkmayı dener. Yalnız dokunmak
/// yılanı hareket ettirmez (Sihirli Çubuk / Renk Kutusu seçimi hariç).
class _SnakeTile extends StatefulWidget {
  const _SnakeTile({
    required this.car,
    required this.geo,
    required this.origin,
    required this.session,
    required this.enabled,
    required this.wandMode,
    required this.highlighted,
    required this.onStep,
    required this.onDragStart,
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

  /// Ucu ([fromTail]) komşu hücreye götür (tahta dışı = kapı denemesi).
  final void Function(int row, int col, {required bool fromTail}) onStep;
  final VoidCallback onDragStart;
  final VoidCallback onWand;
  final VoidCallback onBump;

  /// Bir kutuluk adımın süresi.
  static const Duration stepDuration = Duration(milliseconds: 90);

  @override
  State<_SnakeTile> createState() => _SnakeTileState();
}

class _SnakeTileState extends State<_SnakeTile> with TickerProviderStateMixin {
  late final AnimationController _bump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  Offset _bumpDir = Offset.zero;
  bool _bumpHit = false;

  /// Son adımın akışı: [_trail] boyunca gövde penceresi 0 → 1 kayar.
  late final AnimationController _slide = AnimationController(
    vsync: this,
    duration: _SnakeTile.stepDuration,
  )..value = 1;
  List<(int, int)>? _trail;
  bool _trailFromTail = false;

  // Sürükleme.
  bool _fromTail = false;
  (int, int)? _sent;
  (int, int)? _blocked;

  @override
  void dispose() {
    _bump.dispose();
    _slide.dispose();
    super.dispose();
  }

  List<(int, int)> get _body => widget.car.body!;

  @override
  void didUpdateWidget(_SnakeTile old) {
    super.didUpdateWidget(old);
    final a = old.car.body!;
    final b = _body;
    if (listEquals(a, b) || a.length != b.length) return;
    final n = b.length;
    // Baş bir adım: yeni baş + eski gövdenin ilk n-1'i.
    if (listEquals(b.sublist(1), a.sublist(0, n - 1))) {
      _startSlide([...a.reversed, b.first], fromTail: false);
    } else if (listEquals(b.sublist(0, n - 1), a.sublist(1))) {
      _startSlide([...a, b.last], fromTail: true);
    } else {
      _trail = null;
    }
  }

  void _startSlide(List<(int, int)> trail, {required bool fromTail}) {
    _trail = trail;
    _trailFromTail = fromTail;
    _slide.forward(from: 0);
  }

  Offset _center((int, int) c) =>
      widget.origin +
      widget.geo.cellOrigin(c.$1, c.$2) +
      Offset(widget.geo.cellSize / 2, widget.geo.cellSize / 2);

  /// Parmağın altındaki hücre (tahta dışı da olabilir).
  (int, int) _cellAt(Offset local) {
    final p = local - widget.origin;
    final pitch = widget.geo.pitch;
    return ((p.dy / pitch).floor(), (p.dx / pitch).floor());
  }

  /// Engele çarpma: öne atılır, ses, geri seker.
  void _lunge(Offset dir) {
    _bumpDir = dir;
    _bumpHit = false;
    _bump.forward(from: 0);
  }

  void _panStart(DragStartDetails d) {
    final cell = _cellAt(d.localPosition);
    final body = _body;
    final i = body.indexOf(cell);
    _fromTail = i < 0
        ? (_center(body.last) - d.localPosition).distance <
              (_center(body.first) - d.localPosition).distance
        : i >= body.length / 2;
    _sent = null;
    _blocked = null;
    widget.onDragStart();
  }

  void _panUpdate(DragUpdateDetails d) {
    final body = _body;
    final end = _fromTail ? body.last : body.first;
    if (_sent != null && _sent != end) return; // önceki adım işleniyor
    final target = _cellAt(d.localPosition);
    var dr = target.$1 - end.$1;
    var dc = target.$2 - end.$2;
    if (dr == 0 && dc == 0) return;
    // Parmak birden çok kutu ötedeyse baskın eksende tek adım.
    if (dr.abs() >= dc.abs()) {
      dr = dr.sign;
      dc = 0;
    } else {
      dc = dc.sign;
      dr = 0;
    }
    final next = (end.$1 + dr, end.$2 + dc);
    final (r, c) = next;
    final geo = widget.geo;
    final inside = r >= 0 && c >= 0 && r < geo.rows && c < geo.cols;
    if (inside &&
        !widget.session
            .snakeStepsOf(widget.car.id, fromTail: _fromTail)
            .contains(next)) {
      if (_blocked != next) {
        _blocked = next;
        _lunge(Offset(dc.toDouble(), dr.toDouble()));
      }
      return;
    }
    _blocked = null;
    _sent = next;
    widget.onStep(r, c, fromTail: _fromTail);
  }

  Offset get _bumpOffset {
    final t = _bump.value;
    if (t == 0 || t == 1) return Offset.zero;
    final reach = widget.geo.gap + 7;
    if (t < 0.4) return _bumpDir * reach * Curves.easeIn.transform(t / 0.4);
    if (!_bumpHit) {
      _bumpHit = true;
      widget.onBump();
    }
    final k = (t - 0.4) / 0.6;
    return _bumpDir * reach * (1 - Curves.elasticOut.transform(k));
  }

  _SnakePainter _painter() {
    final car = widget.car;
    final trail = _trail;
    final glow = widget.highlighted || widget.wandMode;
    if (trail != null && _slide.value < 1) {
      final w = _snakeWindow(
        [for (final c in trail) _center(c)],
        _body.length,
        _slide.value,
      );
      return _SnakePainter(
        points: _trailFromTail ? w.points.reversed.toList() : w.points,
        joints: w.joints,
        cell: widget.geo.cellSize,
        color: car.color,
        shell: car.shell,
        frozen: car.isFrozen,
        glow: glow,
      );
    }
    return _SnakePainter(
      points: [for (final c in _body) _center(c)],
      cell: widget.geo.cellSize,
      color: car.color,
      shell: car.shell,
      frozen: car.isFrozen,
      glow: glow,
    );
  }

  @override
  Widget build(BuildContext context) {
    final drag = widget.enabled && !widget.wandMode;
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: Listenable.merge([_bump, _slide]),
        builder: (context, _) => Transform.translate(
          offset: _bumpOffset,
          child: GestureDetector(
            behavior: HitTestBehavior.deferToChild,
            onTap: widget.wandMode ? widget.onWand : null,
            onPanStart: drag ? _panStart : null,
            onPanUpdate: drag ? _panUpdate : null,
            child: CustomPaint(size: Size.infinite, painter: _painter()),
          ),
        ),
      ),
    );
  }
}

/// [trail] boyunca [length] hücrelik gövde penceresi; [s] kadar (hücre)
/// ilerlemiş. Noktalar ilerleyen uçtan geriye; vagon araları ayrıca.
({List<Offset> points, List<Offset> joints}) _snakeWindow(
  List<Offset> trail,
  int length,
  double s,
) {
  final headU = length - 1 + s;
  final tailU = s;
  Offset at(double u) {
    final i = u.floor().clamp(0, trail.length - 2);
    return Offset.lerp(trail[i], trail[i + 1], u - i)!;
  }

  final points = <Offset>[at(headU)];
  for (var k = headU.ceil() - 1; k > tailU; k--) {
    if (k < headU) points.add(trail[k]);
  }
  points.add(at(tailU));
  final joints = [
    for (var j = tailU.floor(); j < headU; j++)
      if (j + 0.5 > tailU && j + 0.5 < headU) at(j + 0.5),
  ];
  return (points: points, joints: joints);
}

/// Yılan gövdesini çizer. [points]: baştan kuyruğa şerit noktaları (hücre
/// merkezleri ve köşeler); [joints]: vagon aralarının konumları.
class _SnakePainter extends CustomPainter {
  _SnakePainter({
    required this.points,
    required this.cell,
    required this.color,
    this.shell,
    this.frozen = false,
    this.glow = false,
    List<Offset>? joints,
  }) : joints = joints ?? _midpoints(points);

  final List<Offset> points;
  final List<Offset> joints;
  final double cell;
  final CarColor color;

  /// İki renkli araçta dış çerçevenin rengi (gövdenin çevresinde kalın şerit).
  final CarColor? shell;
  final bool frozen;
  final bool glow;

  static List<Offset> _midpoints(List<Offset> p) => [
    for (var i = 0; i + 1 < p.length; i++) (p[i] + p[i + 1]) / 2,
  ];

  Path get _spine {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    return path;
  }

  /// Figma Araç/* paleti: (koyu kenar, gövde, parlaklık).
  static (Color, Color, Color) _palette(
    CarColor color, {
    required bool frozen,
  }) {
    if (frozen) {
      return (
        const Color(0xFF7FA8C2),
        const Color(0xFFBFE3F5),
        const Color(0xFFEAF7FF),
      );
    }
    return switch (color) {
      CarColor.red => (
        const Color(0xFFB8261C),
        const Color(0xFFE84639),
        const Color(0xFFFF9A8C),
      ),
      CarColor.blue => (
        const Color(0xFF1C55C2),
        const Color(0xFF2F7BEA),
        const Color(0xFF8CC0FF),
      ),
      CarColor.yellow => (
        const Color(0xFFC98A0E),
        const Color(0xFFFFC531),
        const Color(0xFFFFE79A),
      ),
      CarColor.green => (
        const Color(0xFF25922A),
        const Color(0xFF3CC23A),
        const Color(0xFF9BEA8F),
      ),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    // Figma ölçüleri 46 px hücreye göre; hücre boyuna ölçeklenir.
    final k = cell / 46;
    final (dark, base, light) = _palette(color, frozen: frozen);
    final spine = points.length == 1
        ? (Path()..addOval(Rect.fromCircle(center: points.first, radius: 0.1)))
        : _spine;
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (glow) {
      canvas.drawPath(
        spine,
        stroke(Colors.white.withValues(alpha: 0.9), 50 * k)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    final outer = shell;
    if (outer != null) {
      // Dış çerçeve: kendi paletiyle 44 px şerit, içinde beyaz ayraç; gövde
      // daha ince çizilir (iki renk birlikte okunur).
      final (sDark, sBase, sLight) = _palette(outer, frozen: frozen);
      canvas
        ..drawPath(spine, stroke(sDark, 46 * k))
        ..drawPath(spine, stroke(sBase, 42 * k))
        ..drawPath(spine, stroke(sLight.withValues(alpha: 0.5), 38 * k))
        ..drawPath(spine, stroke(sBase, 34 * k))
        ..drawPath(spine, stroke(Colors.white.withValues(alpha: 0.9), 28 * k))
        ..drawPath(spine, stroke(dark, 25 * k))
        ..drawPath(spine, stroke(base, 21 * k))
        ..drawPath(spine, stroke(light.withValues(alpha: 0.55), 6 * k));
    } else {
      // Koyu kenar 40, gövde 35, ortada parlaklık 9 (%55).
      canvas
        ..drawPath(spine, stroke(dark, 40 * k))
        ..drawPath(spine, stroke(base, 35 * k))
        ..drawPath(spine, stroke(light.withValues(alpha: 0.55), 9 * k));
    }

    // Hücre araları: şeride dik 30 px, 2.2 px, koyu %45.
    final joint = Paint()
      ..color = dark.withValues(alpha: 0.45)
      ..strokeWidth = 2.2 * k
      ..strokeCap = StrokeCap.round;
    for (final j in joints) {
      final d = _dirAt(j);
      final n = Offset(-d.dy, d.dx) * (15 * k);
      canvas.drawLine(j - n, j + n, joint);
    }

    if (points.length < 2) return;
    _drawHead(canvas, points.first, _unit(points[0] - points[1]), dark, k);
    _drawTail(
      canvas,
      points.last,
      _unit(points.last - points[points.length - 2]),
      dark,
      k,
    );
  }

  /// Ön cam 22×6 (uçtan 7 px geride) + iki far (r 3.3, 15 px önde, ±10).
  void _drawHead(Canvas canvas, Offset p, Offset d, Color dark, double k) {
    final n = Offset(-d.dy, d.dx);
    final angle = math.atan2(d.dy, d.dx) + math.pi / 2;
    final glass = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 22 * k, height: 6 * k),
      Radius.circular(2.5 * k),
    );
    final edge = Paint()
      ..color = dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * k;
    canvas
      ..save()
      ..translate(p.dx + d.dx * 7 * k, p.dy + d.dy * 7 * k)
      ..rotate(angle)
      ..drawRRect(glass, Paint()..color = const Color(0xFFE3F3FF))
      ..drawRRect(glass, edge)
      ..restore();
    final lamp = Paint()..color = const Color(0xFFFFF1A8);
    final ring = Paint()
      ..color = dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = k;
    for (final s in const [-1, 1]) {
      final c = p + d * (15 * k) + n * (s * 10 * k);
      canvas
        ..drawCircle(c, 3.3 * k, lamp)
        ..drawCircle(c, 3.3 * k, ring);
    }
  }

  /// Stop lambaları: r 3, uçtan 14 px dışarıda, ±11.
  void _drawTail(Canvas canvas, Offset p, Offset d, Color dark, double k) {
    final n = Offset(-d.dy, d.dx);
    final lamp = Paint()..color = const Color(0xFFFF4D4D);
    final ring = Paint()
      ..color = dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = k;
    for (final s in const [-1, 1]) {
      final c = p + d * (14 * k) + n * (s * 11 * k);
      canvas
        ..drawCircle(c, 3 * k, lamp)
        ..drawCircle(c, 3 * k, ring);
    }
  }

  /// [at] noktasının üzerinde olduğu şerit parçasının yönü.
  Offset _dirAt(Offset at) {
    for (var i = 0; i + 1 < points.length; i++) {
      final a = points[i];
      final b = points[i + 1];
      final ab = b - a;
      final len = ab.distance;
      if (len == 0) continue;
      final t = ((at - a).dx * ab.dx + (at - a).dy * ab.dy) / (len * len);
      final proj = a + ab * t;
      if (t >= -0.01 && t <= 1.01 && (proj - at).distance < 1) {
        return ab / len;
      }
    }
    return const Offset(1, 0);
  }

  static Offset _unit(Offset o) =>
      o.distance == 0 ? const Offset(1, 0) : o / o.distance;

  /// Yalnız gövde şeridine dokunuş sayılır (sınır kutusunun boş köşeleri
  /// alttaki araçlara geçer).
  @override
  bool? hitTest(Offset position) {
    final r = cell * 0.5;
    if (points.length == 1) return (points.first - position).distance <= r;
    for (var i = 0; i + 1 < points.length; i++) {
      final rect = Rect.fromPoints(points[i], points[i + 1]).inflate(r);
      if (rect.contains(position)) return true;
    }
    return false;
  }

  @override
  bool shouldRepaint(_SnakePainter old) =>
      !listEquals(old.points, points) ||
      old.color != color ||
      old.shell != shell ||
      old.frozen != frozen ||
      old.glow != glow ||
      old.cell != cell;
}

/// Çıkan yılan: gövde yolu izleyerek kapıya kıvrılır ve tünele girer
/// (tahta çerçevesine kırpılı katmanda çizilir).
class _DepartingSnake extends StatelessWidget {
  const _DepartingSnake({
    required this.departure,
    required this.route,
    required this.geo,
    required this.origin,
    super.key,
  });

  final _Departure departure;
  final SnakeRoute route;
  final BoardGeometry geo;
  final Offset origin;

  /// Hücre başına süre.
  static const Duration step = Duration(milliseconds: 75);

  /// Toplam adım: yol + gövdenin tamamen tünele girmesi.
  static int steps(SnakeRoute route, int length) =>
      route.path.length + length + 1;

  static Duration durationOf(SnakeRoute route, int length) =>
      step * steps(route, length);

  /// Baş kapı ağzına vardığı an.
  static Duration arrivalOf(SnakeRoute route) =>
      step * (route.path.length + 0.5);

  @override
  Widget build(BuildContext context) {
    final car = departure.car;
    final body = route.leading(car.body!);
    final half = Offset(geo.cellSize / 2, geo.cellSize / 2);
    Offset center((int, int) c) => origin + geo.cellOrigin(c.$1, c.$2) + half;
    final (or, oc) = SnakeRules.outward(route.gate.side);
    final edge = route.path.isEmpty ? body.first : route.path.last;
    // Yol: kuyruktan başa gövde, sonra kapıya giden hücreler, sonra tünel.
    final trail = <Offset>[
      for (final c in body.reversed) center(c),
      for (final c in route.path) center(c),
      for (var k = 1; k <= body.length + 2; k++)
        center((edge.$1 + or * k, edge.$2 + oc * k)),
    ];
    final length = body.length;
    final total = steps(route, length);
    return Positioned.fill(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: total.toDouble()),
        duration: durationOf(route, length),
        curve: Curves.easeInSine,
        builder: (context, s, _) {
          final w = _snakeWindow(trail, length, s);
          final points = w.points;
          final joints = w.joints;
          return CustomPaint(
            painter: _SnakePainter(
              points: points,
              joints: joints,
              cell: geo.cellSize,
              color: car.color,
            ),
          );
        },
      ),
    );
  }
}
