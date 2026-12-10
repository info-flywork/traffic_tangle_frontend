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
  @override
  void initState() {
    super.initState();
    if (!BusSprites.ready) {
      unawaited(
        BusSprites.load().then((_) {
          if (mounted) setState(() {});
        }),
      );
    }
  }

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
  /// Parmak bir sonraki hücreye varmadan gövde onu izler: [_peekTrail]
  /// boyunca [_peekF] (0–0.5 hücre) kadar önden kayar; adım gelince
  /// akış kaldığı yerden sürer (kare kare zıplamaz).
  List<(int, int)>? _peekTrail;
  double _peekF = 0;
  double _slideFrom = 0;
  bool _fromTail = false;
  (int, int)? _sent;
  (int, int)? _blocked;

  @override
  void dispose() {
    _bump.dispose();
    _slide.dispose();
    _Bus3D.remove(widget.car.id);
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
    final from = _slideFrom;
    _slideFrom = 0;
    _slide.forward(from: from);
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
    final pitch = widget.geo.pitch;
    final v = d.localPosition - _center(end);
    if (v.distance < 2) return _setPeek(null, 0);
    // Baskın eksende tek adımlık yön.
    final (dr, dc) = v.dy.abs() >= v.dx.abs()
        ? (v.dy.sign.toInt(), 0)
        : (0, v.dx.sign.toInt());
    final next = (end.$1 + dr, end.$2 + dc);
    final (r, c) = next;
    final geo = widget.geo;
    final inside = r >= 0 && c >= 0 && r < geo.rows && c < geo.cols;
    final allowed =
        !inside ||
        widget.session
            .snakeStepsOf(widget.car.id, fromTail: _fromTail)
            .contains(next);
    if (!allowed) {
      _setPeek(null, 0);
      if (_cellAt(d.localPosition) == next && _blocked != next) {
        _blocked = next;
        _lunge(Offset(dc.toDouble(), dr.toDouble()));
      }
      return;
    }
    _blocked = null;
    final along = (dr != 0 ? v.dy * dr : v.dx * dc) / pitch;
    if (along < 0.5) {
      // Henüz hücre sınırında değil: gövde parmağı izler.
      final trail = _fromTail ? [...body, next] : [...body.reversed, next];
      return _setPeek(trail, along.clamp(0, 0.5));
    }
    _slideFrom = _peekF.clamp(0, 0.5);
    _setPeek(null, 0);
    _sent = next;
    widget.onStep(r, c, fromTail: _fromTail);
  }

  void _setPeek(List<(int, int)>? trail, double f) {
    if (trail == null && _peekTrail == null) return;
    setState(() {
      _peekTrail = trail;
      _peekF = f;
    });
  }

  void _panEnd([Object? _]) => _setPeek(null, 0);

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
    final peek = _peekTrail;
    if (peek != null && _slide.value >= 1) {
      final w = _snakeWindow(
        [for (final c in peek) _center(c)],
        _body.length,
        _peekF,
      );
      return _SnakePainter(
        points: _fromTail ? w.points.reversed.toList() : w.points,
        joints: w.joints,
        cell: widget.geo.cellSize,
        color: car.color,
        shell: car.shell,
        frozen: car.isFrozen,
        glow: glow,
        busKey: widget.car.id,
        shift: _bumpOffset,
      );
    }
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
        busKey: widget.car.id,
        shift: _bumpOffset,
      );
    }
    return _SnakePainter(
      points: [for (final c in _body) _center(c)],
      cell: widget.geo.cellSize,
      color: car.color,
      shell: car.shell,
      frozen: car.isFrozen,
      glow: glow,
      busKey: widget.car.id,
      shift: _bumpOffset,
    );
  }

  @override
  Widget build(BuildContext context) {
    final drag = widget.enabled && !widget.wandMode;
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: Listenable.merge([_bump, _slide, _Bus3D.active]),
        builder: (context, _) => Transform.translate(
          offset: _bumpOffset,
          child: GestureDetector(
            behavior: HitTestBehavior.deferToChild,
            onTap: widget.wandMode ? widget.onWand : null,
            onPanStart: drag ? _panStart : null,
            onPanUpdate: drag ? _panUpdate : null,
            onPanEnd: drag ? _panEnd : null,
            onPanCancel: drag ? _panEnd : null,
            child: CustomPaint(
              size: Size.infinite,
              painter: _painter(),
            ),
          ),
        ),
      ),
    );
  }
}

/// [trail] boyunca [length] hücrelik gövde penceresi; [s] kadar (hücre)
/// ilerlemiş. Noktalar ilerleyen uçtan geriye; vagon araları ayrıca.
/// Baştan kuyruğa şeridin [r] içinde kalan kısmı; dışarı taşan uç kenarda
/// kesilir. Tamamı dışarıdaysa boş.
List<Offset> _clipToRect(
  List<Offset> pts,
  Rect r, {
  double minLength = 1,
}) {
  Offset cut(Offset a, Offset b) {
    // a içeride, b dışarıda: a→b doğrusunun kenarı kestiği nokta.
    var t = 1.0;
    final d = b - a;
    if (d.dx > 0) t = math.min(t, (r.right - a.dx) / d.dx);
    if (d.dx < 0) t = math.min(t, (r.left - a.dx) / d.dx);
    if (d.dy > 0) t = math.min(t, (r.bottom - a.dy) / d.dy);
    if (d.dy < 0) t = math.min(t, (r.top - a.dy) / d.dy);
    return a + d * t.clamp(0.0, 1.0);
  }

  bool inR(Offset p) =>
      p.dx >= r.left - 0.01 &&
      p.dx <= r.right + 0.01 &&
      p.dy >= r.top - 0.01 &&
      p.dy <= r.bottom + 0.01;
  final first = pts.indexWhere(inR);
  if (first < 0) return const [];
  final out = <Offset>[if (first > 0) cut(pts[first], pts[first - 1])];
  for (var i = first; i < pts.length && inR(pts[i]); i++) {
    out.add(pts[i]);
  }
  // Kapıya girmekte olan kısa uç (kütük gibi görünür) gösterilmez.
  var len = 0.0;
  for (var i = 1; i < out.length; i++) {
    len += (out[i] - out[i - 1]).distance;
  }
  if (out.length < 2 || len < minLength) return const [];
  return out;
}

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
    this.busKey,
    this.shift = Offset.zero,
    this.vanish = 0,
    List<Offset>? joints,
  }) : joints = joints ?? _midpoints(points);

  /// Verilirse şerit 3D köprüye yazılır; 3D etkinse gövde 2D çizilmez.
  final Object? busKey;
  final Offset shift;
  final double vanish;
  final bool flat = !_Bus3D.active.value;

  final List<Offset> points;
  final List<Offset> joints;

  /// Otobüs görselleri yüklenince bir kez yeniden çizilir.
  final bool spritesReady = BusSprites.ready;
  final double cell;
  final CarColor color;

  /// İki renkli araçta dış çerçevenin rengi (gövdenin çevresinde kalın şerit).
  final CarColor? shell;
  final bool frozen;
  final bool glow;

  static List<Offset> _midpoints(List<Offset> p) => [
    for (var i = 0; i + 1 < p.length; i++) (p[i] + p[i + 1]) / 2,
  ];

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
        const Color(0xFFD42A19),
        const Color(0xFFF94639),
        const Color(0xFFFF9A8C),
      ),
      CarColor.blue => (
        const Color(0xFF1B95DA),
        const Color(0xFF2EC2FD),
        const Color(0xFFA5E6FF),
      ),
      CarColor.yellow => (
        const Color(0xFFDDA200),
        const Color(0xFFFEC607),
        const Color(0xFFFFE58A),
      ),
      CarColor.green => (
        const Color(0xFF2A8F24),
        const Color(0xFF4DBF40),
        const Color(0xFFA2EA95),
      ),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final key = busKey;
    if (points.isEmpty) {
      // 3D'de son kare takılı kalmasın: boş kare otobüsü gizler.
      if (key != null)
        _Bus3D.put(key, _Bus3DFrame(const [], color, frozen: false));
      return;
    }
    if (key != null) {
      _Bus3D.put(
        key,
        _Bus3DFrame(
          [for (final p in points) p + shift],
          color,
          frozen: frozen,
          shell: shell,
          vanish: vanish,
        ),
      );
      if (!flat) {
        return;
      }
    }
    // Figma ölçüleri 46 px hücreye göre; hücre boyuna ölçeklenir.
    final k = cell / 46;
    final (dark, base, light) = _palette(color, frozen: frozen);
    // Otobüs gövdesi: uçlar yarım daire değil, köşeleri yuvarlatılmış kare.
    // Çizgi uçları düz kesilir ve gövde yarı genişlik kadar uzatılır; sonra
    // köşeler katmandan silinir.
    final hw = (shell != null ? 46 : 42) * k / 2;
    final spine = points.length == 1
        ? (Path()..addOval(Rect.fromCircle(center: points.first, radius: 0.1)))
        : _busSpine(hw);
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = points.length == 1 ? StrokeCap.round : StrokeCap.butt
      ..strokeJoin = StrokeJoin.round;

    if (glow) {
      canvas.drawPath(
        spine,
        stroke(Colors.white.withValues(alpha: 0.9), 50 * k)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    // Zemine düşen yumuşak gölge: araç tahtadan kalkmış görünür.
    canvas
      ..drawPath(
        spine.shift(Offset(0, 5 * k)),
        stroke(Colors.black.withValues(alpha: 0.28), 2 * hw)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 * k),
      )
      ..save();
    final sprites = !frozen && BusSprites.ready;
    if (points.length >= 2 && !sprites) _drawWheels(canvas, hw, k);
    canvas.saveLayer(null, Paint());
    final outer = shell;
    final bodyW = outer != null ? 25 * k : 42 * k;
    if (outer != null) {
      final (sDark, sBase, sLight) = _palette(outer, frozen: frozen);
      _tube(canvas, spine, stroke, sDark, sBase, sLight, 46 * k, 30 * k);
      canvas.drawPath(
        spine,
        stroke(Colors.white.withValues(alpha: 0.9), 28 * k),
      );
      _tube(canvas, spine, stroke, dark, base, light, 25 * k, 14 * k);
    } else {
      _tube(canvas, spine, stroke, dark, base, light, 42 * k, 24 * k);
    }
    // Parlak plastik: üst-sol yana kaymış ışık şeridi.
    final gloss = spine.shift(Offset(-4 * k, -5 * k));
    canvas
      ..drawPath(gloss, stroke(Colors.white.withValues(alpha: 0.22), 11 * k))
      ..drawPath(gloss, stroke(Colors.white.withValues(alpha: 0.45), 4 * k));
    if (points.length >= 2) {
      _roundEnd(canvas, points.first, _unit(points[0] - points[1]), hw);
      _roundEnd(
        canvas,
        points.last,
        _unit(points.last - points[points.length - 2]),
        hw,
      );
    }
    canvas
      ..restore()
      ..restore();

    if (points.length < 2) return;
    final headDir = _unit(points[0] - points[1]);
    final tailDir = _unit(points.last - points[points.length - 2]);
    if (sprites) {
      _drawSprite(
        canvas,
        BusSprites.of(color, head: false)!,
        points.last,
        tailDir,
        hw,
      );
      _drawSprite(
        canvas,
        BusSprites.of(color, head: true)!,
        points.first,
        headDir,
        hw,
      );
      return;
    }
    _drawHead(canvas, points.first, headDir, dark, k);
    _drawTail(canvas, points.last, tailDir, dark, k);
  }

  /// Figma otobüs ucu: görselin üst kenarı (burun / arka) uçta, alt kenarı
  /// gövdeye doğru; gövde genişliği görseldeki 200 px'e oturur.
  void _drawSprite(Canvas canvas, ui.Image img, Offset p, Offset d, double hw) {
    final s = 2 * hw / BusSprites.bodyPx;
    final w = img.width * s;
    // Yalnız uç hücresi: burundan hücre ortasının biraz gerisine kadar;
    // alt kenar gövdeye yumuşakça karışır (dönüşlere taşmaz).
    final visible = math.min(img.height * s, hw + cell * 0.42);
    final srcH = visible / s;
    final dst = Rect.fromLTWH(-w / 2, -hw, w, visible);
    canvas
      ..save()
      ..translate(p.dx, p.dy)
      ..rotate(math.atan2(d.dy, d.dx) + math.pi / 2)
      ..saveLayer(dst.inflate(2), Paint())
      ..drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), srcH),
        dst,
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..drawRect(
        dst,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, 0.72, 1],
            colors: [
              Colors.white,
              Colors.white,
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(dst),
      )
      ..restore()
      ..restore();
  }

  /// Uçları yarı genişlik kadar uzatılmış omurga (düz kesik uçlar için).
  Path _busSpine(double ext) {
    final pts = [...points];
    pts[0] = pts[0] + _unit(points[0] - points[1]) * ext;
    final n = pts.length - 1;
    pts[n] = pts[n] + _unit(points[n] - points[n - 1]) * ext;
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final q in pts.skip(1)) {
      path.lineTo(q.dx, q.dy);
    }
    return path;
  }

  /// Uçtaki kare kesitin iki köşesini katmandan siler (yuvarlatılmış kare).
  void _roundEnd(Canvas canvas, Offset p, Offset d, double hw) {
    final r = hw * 0.6;
    final mask = Path.combine(
      PathOperation.difference,
      Path()..addRect(Rect.fromLTRB(0, -hw - 10, hw + 10, hw + 10)),
      Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(-hw, -hw, hw, hw),
          Radius.circular(r),
        ),
      ),
    );
    canvas
      ..save()
      ..translate(p.dx, p.dy)
      ..rotate(math.atan2(d.dy, d.dx))
      ..drawPath(mask, Paint()..blendMode = BlendMode.dstOut)
      ..restore();
  }

  /// Boru hacmi: kenardan merkeze koyu → gövde → açık renge giden iç içe
  /// çizgiler (silindir gibi gölgelenir).
  void _tube(
    Canvas canvas,
    Path spine,
    Paint Function(Color, double) stroke,
    Color dark,
    Color base,
    Color light,
    double outer,
    double inner,
  ) {
    const steps = 7;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final w = outer - (outer - inner) * t;
      canvas.drawPath(spine, stroke(Color.lerp(dark, base, t)!, w));
    }
    const lightSteps = 5;
    for (var i = 1; i <= lightSteps; i++) {
      final t = i / lightSteps;
      final w = inner * (1 - 0.7 * t);
      canvas.drawPath(
        spine,
        stroke(Color.lerp(base, light, t * 0.8)!, w),
      );
    }
  }

  /// Ön cam 22×6 (uçtan 7 px geride) + iki far (r 3.3, 15 px önde, ±10).
  /// [c] merkezli, [d] yönüne döndürülmüş yuvarlak dikdörtgen (yerel x: yön).
  void _local(
    Canvas canvas,
    Offset c,
    Offset d,
    double along,
    double across,
    double r,
    Paint paint,
  ) {
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(math.atan2(d.dy, d.dx))
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: along, height: across),
          Radius.circular(r),
        ),
        paint,
      )
      ..restore();
  }

  /// Ön ve arka hücrede gövdenin iki yanından taşan koyu tekerlekler.
  void _drawWheels(Canvas canvas, double hw, double k) {
    final tire = Paint()..color = const Color(0xFF1E2233);
    final ends = [
      (points.first, _unit(points[0] - points[1])),
      (points.last, _unit(points.last - points[points.length - 2])),
    ];
    for (final (p, d) in ends) {
      final n = Offset(-d.dy, d.dx);
      for (final s in const [-1, 1]) {
        _local(
          canvas,
          p + d * (4 * k) + n * (s * (hw + 0.5 * k)),
          d,
          15 * k,
          7 * k,
          2.5 * k,
          tire,
        );
      }
    }
  }

  /// Ön yüz: geniş ön cam üstünde iri gözler, burunda farlar ve tampon.
  void _drawHead(Canvas canvas, Offset p, Offset d, Color dark, double k) {
    final n = Offset(-d.dy, d.dx);
    final glassC = p + d * (3 * k);
    canvas
      ..save()
      ..translate(glassC.dx, glassC.dy)
      ..rotate(math.atan2(d.dy, d.dx));
    final glass = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 22 * k, height: 36 * k),
      Radius.circular(8 * k),
    );
    canvas
      ..drawRRect(
        glass,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFF8EC9F2), Color(0xFFDDF2FF)],
          ).createShader(glass.outerRect),
      )
      ..drawRRect(
        glass,
        Paint()
          ..color = dark.withValues(alpha: 0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4 * k,
      )
      ..restore();
    // Gözler ön camın üstünde.
    final white = Paint()..color = Colors.white;
    final rim = Paint()
      ..color = const Color(0xFF1B1B2F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2 * k;
    final pupil = Paint()..color = const Color(0xFF1B1B2F);
    for (final s in const [-1, 1]) {
      final c = glassC + n * (s * 8.5 * k);
      final pc = c + d * (1.8 * k);
      canvas
        ..drawCircle(c, 7.8 * k, white)
        ..drawCircle(c, 7.8 * k, rim)
        ..drawCircle(pc, 4.4 * k, pupil)
        ..drawCircle(pc + Offset(-1.1 * k, -1.1 * k), 1.1 * k, white);
    }
    // Burun: farlar ve ince tampon.
    final lamp = Paint()..color = const Color(0xFFFFE27A);
    for (final s in const [-1, 1]) {
      canvas.drawCircle(p + d * (17 * k) + n * (s * 13 * k), 2.6 * k, lamp);
    }
    _local(
      canvas,
      p + d * (20 * k),
      d,
      2.4 * k,
      22 * k,
      1.2 * k,
      Paint()..color = dark.withValues(alpha: 0.55),
    );
  }

  /// Arka yüz: koyu arka cam ve köşelerde stop lambaları.
  void _drawTail(Canvas canvas, Offset p, Offset d, Color dark, double k) {
    final n = Offset(-d.dy, d.dx);
    _local(
      canvas,
      p + d * (11 * k),
      d,
      6 * k,
      26 * k,
      2.5 * k,
      Paint()..color = const Color(0xFF2B3A5C).withValues(alpha: 0.85),
    );
    final lamp = Paint()..color = const Color(0xFFFF4D4D);
    for (final s in const [-1, 1]) {
      _local(
        canvas,
        p + d * (17 * k) + n * (s * 13 * k),
        d,
        3.5 * k,
        6 * k,
        1.5 * k,
        lamp,
      );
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
      old.cell != cell ||
      old.shift != shift ||
      old.vanish != vanish ||
      old.flat != flat ||
      old.spritesReady != spritesReady;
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
    final busKey = 'dep${departure.serial}';
    // Burun (yarım hücre) kenarı aşmasın diye biraz içeriden kırpılır.
    final inside = (origin & geo.size).deflate(geo.cellSize * 0.1);
    return Positioned.fill(
      child: _Bus3DClaim(
        id: busKey,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: total.toDouble()),
          duration: durationOf(route, length),
          // Süpürge gibi: yavaş başlar, kapıya yaklaştıkça hızla çekilir.
          curve: Curves.easeInQuad,
          builder: (context, s, _) {
            final w = _snakeWindow(trail, length, s);
            // 3D otobüs tahta kırpmasına girmez: kapıdan geçen kısmı burada
            // kesilir, otobüs kapıya girerek kaybolur.
            final points = _clipToRect(
              w.points,
              inside,
              minLength: geo.cellSize * 0.9,
            );
            final joints = [
              for (final j in w.joints)
                if (inside.contains(j)) j,
            ];
            return CustomPaint(
              painter: _SnakePainter(
                points: points,
                joints: joints,
                cell: geo.cellSize,
                color: car.color,
                busKey: busKey,
              ),
            );
          },
        ),
      ),
    );
  }
}
