part of '../game_view.dart';

/// Tahtadan ayrılan bir araç: son görünüşü + çıktığı kapı (yoksa null:
/// Sihirli Çubuk / Renk Kutusu).
typedef _Departure = ({
  CarView car,
  Gate? gate,
  SnakeRoute? snake,
  int serial,
});

/// Araç tahtadan ayrılınca oynayan çıkış efekti. Snapshot'tan düşen her araç
/// için: araç kapıdan tünele kayar (tahtaya kırpılı) ve kapı ağzında renkli
/// bir halka + kıvılcım patlar. Kapısız çıkışta araç yerinde küçülüp kaybolur.
class _ExitFxLayer extends StatefulWidget {
  const _ExitFxLayer({
    required this.blocks,
    this.holes = const [],
    required this.cars,
    required this.gates,
    required this.geo,
    required this.boardHeight,
  });

  final List<(int, int)> blocks;
  final List<(int, int)> holes;
  final List<CarView> cars;
  final List<GateView> gates;
  final BoardGeometry geo;
  final double boardHeight;

  static const Duration duration = Duration(milliseconds: 650);

  /// Süren çıkış animasyonlarının biteceği an (sonuç ekranı bunu bekler).
  static DateTime busyUntil = DateTime(0);

  @override
  State<_ExitFxLayer> createState() => _ExitFxLayerState();
}

class _ExitFxLayerState extends State<_ExitFxLayer> {
  final List<_Departure> _active = [];

  /// Çerçevesini bırakan iki renkli araçlar (gövde + çerçeve rengi).
  final List<({CarView car, CarColor shell, int serial})> _peels = [];
  int _serial = 0;

  @override
  void didUpdateWidget(_ExitFxLayer old) {
    super.didUpdateWidget(old);
    final now = {for (final c in widget.cars) c.id};
    // Bölüm yeniden kurulduysa (araç sayısı arttı) efekt oynatılmaz.
    if (widget.cars.length > old.cars.length) return;
    final before = {for (final c in old.cars) c.id: c};
    for (final car in widget.cars) {
      final shell = before[car.id]?.shell;
      if (shell == null || car.shell != null) continue;
      final p = (car: car, shell: shell, serial: _serial++);
      _peels.add(p);
      Future<void>.delayed(_ShellPeel.duration, () {
        if (mounted) setState(() => _peels.remove(p));
      });
    }
    for (final car in old.cars) {
      if (now.contains(car.id)) continue;
      final snake = car.isSnake ? _snakeRoute(car, old) : null;
      final d = (
        car: car,
        gate: snake?.gate ?? (car.isSnake ? null : _gateFor(car)),
        snake: snake,
        serial: _serial++,
      );
      _active.add(d);
      final life = snake != null
          ? _DepartingSnake.durationOf(snake, car.length) +
                _ExitFxLayer.duration
          : _ExitFxLayer.duration + _arrival(d);
      final end = DateTime.now().add(life);
      if (end.isAfter(_ExitFxLayer.busyUntil)) _ExitFxLayer.busyUntil = end;
      Future<void>.delayed(life, () {
        if (mounted) setState(() => _active.remove(d));
      });
    }
  }

  /// Yılanın çıkmadan önceki tahtadaki yolu (diğer araçlar engel).
  SnakeRoute? _snakeRoute(CarView car, _ExitFxLayer old) {
    final taken = <(int, int)>{...widget.blocks, ...widget.holes};
    for (final c in old.cars) {
      if (c.id == car.id) continue;
      final body = c.body;
      if (body != null) {
        taken.addAll(body);
        continue;
      }
      for (var r = c.row; r < c.row + c.height; r++) {
        for (var k = c.col; k < c.col + c.width; k++) {
          taken.add((r, k));
        }
      }
    }
    return SnakeRules.route(
      rows: widget.geo.rows,
      cols: widget.geo.cols,
      body: car.body!,
      color: car.color,
      openGates: [
        for (final g in old.gates)
          if (g.isOpen) g.gate,
      ],
      isFree: (r, c) => !taken.contains((r, c)),
    );
  }

  /// Aracın kendi hizasındaki aynı renkli kapı (en yakın kenar).
  Gate? _gateFor(CarView car) {
    Gate? best;
    var bestDist = 1 << 30;
    for (final v in widget.gates) {
      final g = v.gate;
      if (g.color != car.color) continue;
      final int dist;
      if (car.axis == CarAxis.horizontal) {
        if (g.side.axis != CarAxis.horizontal || g.index != car.row) continue;
        dist = g.side == GateSide.left
            ? car.col
            : widget.geo.cols - (car.col + car.width);
      } else {
        if (g.side.axis != CarAxis.vertical || g.index != car.col) continue;
        dist = g.side == GateSide.top
            ? car.row
            : widget.geo.rows - (car.row + car.height);
      }
      if (dist < bestDist) {
        bestDist = dist;
        best = g;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    if (_active.isEmpty && _peels.isEmpty) return const SizedBox.shrink();
    const m = GameBoardArea._margin;
    const t = GameBoardArea._topMargin;
    const inset = GameBoardArea._inset;
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Kayan araç: tahta çerçevesine kırpılı (tünele giriyor).
          Positioned(
            left: m,
            top: t,
            width: GameBoardArea._boardWidth,
            height: widget.boardHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final d in _active)
                    if (d.gate != null && d.snake == null)
                      _SpeedLines(
                        key: ValueKey('lines${d.serial}'),
                        departure: d,
                        geo: widget.geo,
                        origin: const Offset(inset, inset),
                      ),
                  for (final d in _active)
                    if (d.snake != null)
                      _DepartingSnake(
                        key: ValueKey('car${d.serial}'),
                        departure: d,
                        route: d.snake!,
                        geo: widget.geo,
                        origin: const Offset(inset, inset),
                      )
                    else if (d.car.isSnake)
                      // Sihirli çubuk / renk kutusu: yılan yerinde parlayıp
                      // büyüyerek kaybolur (eski araba görseli kullanılmaz).
                      _VanishingSnake(
                        key: ValueKey('car${d.serial}'),
                        car: d.car,
                        geo: widget.geo,
                        origin: const Offset(inset, inset),
                      )
                    else
                      _DepartingCar(
                        key: ValueKey('car${d.serial}'),
                        departure: d,
                        geo: widget.geo,
                        origin: const Offset(inset, inset),
                      ),
                ],
              ),
            ),
          ),
          for (final p in _peels)
            Positioned(
              key: ValueKey('peel${p.serial}'),
              left: m,
              top: t,
              width: GameBoardArea._boardWidth,
              height: widget.boardHeight,
              child: _ShellPeel(
                car: p.car,
                shell: p.shell,
                geo: widget.geo,
                origin: const Offset(inset, inset),
              ),
            ),
          for (final p in _peels)
            _ExitBurst(
              key: ValueKey('peelfx${p.serial}'),
              center: widget.geo
                  .carRect(p.car)
                  .shift(const Offset(m + inset, t + inset))
                  .center,
              color: _ColorDot._fill(p.shell),
              dir: Offset.zero,
              delay: Duration.zero,
            ),
          for (final d in _active)
            _ExitBurst(
              key: ValueKey('fx${d.serial}'),
              center: _burstCenter(d),
              color: _ColorDot._fill(d.car.color),
              dir: _dirOf(d.gate),
              delay: _arrival(d),
            ),
        ],
      ),
    );
  }

  /// Kapının dışa bakan yönü (kapısızsa sıfır).
  static Offset _dirOf(Gate? g) => switch (g?.side) {
    GateSide.left => const Offset(-1, 0),
    GateSide.right => const Offset(1, 0),
    GateSide.top => const Offset(0, -1),
    GateSide.bottom => const Offset(0, 1),
    null => Offset.zero,
  };

  /// Aracın ön ucunun kapıya vardığı an (bulut o zaman patlar). Kayma
  /// easeInCubic: yol = travel·v³ → v = ∛(mesafe / travel).
  Duration _arrival(_Departure d) {
    final snake = d.snake;
    if (snake != null) return _DepartingSnake.arrivalOf(snake);
    final g = d.gate;
    if (g == null) return Duration.zero;
    final geo = widget.geo;
    const inset = GameBoardArea._inset;
    final rect = geo.carRect(d.car).shift(const Offset(inset, inset));
    final gap = switch (g.side) {
      GateSide.left => rect.left,
      GateSide.right => GameBoardArea._boardWidth - rect.right,
      GateSide.top => rect.top,
      GateSide.bottom => widget.boardHeight - rect.bottom,
    };
    final travel = geo.size.longestSide + rect.longestSide;
    final v = math.pow((gap / travel).clamp(0.0, 1.0), 1 / 3).toDouble();
    return _ExitFxLayer.duration * v;
  }

  /// Kapı ağzının ortası; kapısızsa aracın ortası.
  Offset _burstCenter(_Departure d) {
    const origin = Offset(
      GameBoardArea._margin + GameBoardArea._inset,
      GameBoardArea._topMargin + GameBoardArea._inset,
    );
    final geo = widget.geo;
    final g = d.gate;
    if (g == null) return geo.carRect(d.car).shift(origin).center;
    final cell = geo.cellOrigin(
      g.side.axis == CarAxis.horizontal ? g.index : 0,
      g.side.axis == CarAxis.horizontal ? 0 : g.index,
    );
    final mid = origin + cell + Offset(geo.cellSize / 2, geo.cellSize / 2);
    return switch (g.side) {
      GateSide.left => Offset(GameBoardArea._margin, mid.dy),
      GateSide.right => Offset(
        GameBoardArea._margin + GameBoardArea._boardWidth,
        mid.dy,
      ),
      GateSide.top => Offset(mid.dx, GameBoardArea._topMargin),
      GateSide.bottom => Offset(
        mid.dx,
        GameBoardArea._topMargin + widget.boardHeight,
      ),
    };
  }
}

/// Ayrılan aracın hayaleti: kapı yönünde tahtanın dışına hızlanarak kayar;
/// kapısızsa dönerek küçülür ve solar.
class _DepartingCar extends StatelessWidget {
  const _DepartingCar({
    required this.departure,
    required this.geo,
    required this.origin,
    super.key,
  });

  final _Departure departure;
  final BoardGeometry geo;
  final Offset origin;

  @override
  Widget build(BuildContext context) {
    final car = departure.car;
    final gate = departure.gate;
    final rect = geo.carRect(car).shift(origin);
    final sprite = _CarSprite(
      car: car,
      width: rect.width - 4,
      height: rect.height - 4,
    );
    final dir = _ExitFxLayerState._dirOf(gate);
    // Tahtanın tamamını geçecek kadar yol: araç kesin tünelde kaybolur.
    final travel = geo.size.longestSide + rect.longestSide;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: _ExitFxLayer.duration,
      builder: (context, v, child) {
        if (gate == null) {
          final k = Curves.easeInBack.transform(v);
          return Positioned.fromRect(
            rect: rect,
            child: Opacity(
              opacity: (1 - v).clamp(0.0, 1.0),
              child: Transform.rotate(
                angle: v * math.pi,
                child: Transform.scale(
                  scale: (1 - k).clamp(0.0, 1.0),
                  child: child,
                ),
              ),
            ),
          );
        }
        final shift = dir * (travel * Curves.easeInCubic.transform(v));
        return Positioned.fromRect(
          rect: rect.shift(shift),
          // Hızlanırken yön boyunca hafif uzama: "vınn" hissi.
          child: Transform.scale(
            scaleX: dir.dx != 0 ? 1 + 0.12 * v : 1,
            scaleY: dir.dy != 0 ? 1 + 0.12 * v : 1,
            child: child,
          ),
        );
      },
      child: Padding(padding: const EdgeInsets.all(2), child: sprite),
    );
  }
}

/// Kapı ağzının dışında araç renginde duman bulutu (kapıdan "puf" diye
/// çıkış). Kapısızsa bulut aracın yerinde her yöne açılır.
class _ExitBurst extends StatelessWidget {
  const _ExitBurst({
    required this.center,
    required this.color,
    required this.dir,
    required this.delay,
    super.key,
  });

  final Offset center;
  final Color color;
  final Offset dir;

  /// Araç kapıya varana kadar bulut görünmez.
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    // Kapılı çıkış: süpürge gibi kapı ağzına hava / toz çekilir; araç
    // kapıya varınca ağızda kısa bir "fırt" parlaması.
    if (dir != Offset.zero) {
      const vs = 260.0;
      final total = delay + _ExitFxLayer.duration;
      return Positioned(
        left: center.dx - vs / 2,
        top: center.dy - vs / 2,
        width: vs,
        height: vs,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: total,
          builder: (context, v, _) => CustomPaint(
            painter: _VacuumPainter(
              progress: v,
              arrive: delay.inMicroseconds / total.inMicroseconds,
              color: color,
              dir: dir,
            ),
          ),
        ),
      );
    }
    const size = 120.0;
    // Bulut kapının dışına doğru kayık başlar.
    final c = center + dir * 14;
    return Positioned(
      left: c.dx - size / 2,
      top: c.dy - size / 2,
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: delay + _ExitFxLayer.duration,
        builder: (context, v, _) {
          final total = (delay + _ExitFxLayer.duration).inMicroseconds;
          final wait = delay.inMicroseconds / total;
          if (v <= wait) return const SizedBox.shrink();
          return CustomPaint(
            painter: _PuffPainter(
              progress: (v - wait) / (1 - wait),
              color: color,
              dir: dir,
            ),
          );
        },
      ),
    );
  }
}

/// Süpürge emişi: kapının önünde yay biçiminde dağılmış toz ve hava
/// çizgileri dönerek, hızlanarak ve küçülerek kapı ağzına çekilir; ağızda
/// dönen emiş halkası. Araç kapıya vardığında ([arrive]) ağız parlar.
class _VacuumPainter extends CustomPainter {
  _VacuumPainter({
    required this.progress,
    required this.arrive,
    required this.color,
    required this.dir,
  });

  final double progress;
  final double arrive;
  final Color color;
  final Offset dir;

  static const int _count = 40;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final reach = size.shortestSide / 2;
    final side = Offset(-dir.dy, dir.dx);
    final light = Color.lerp(color, Colors.white, 0.55)!;
    // Emiş gücü: başta artar, araç girdikten sonra söner.
    final power = progress < arrive
        ? Curves.easeIn.transform(
            (progress / math.max(arrive, 0.01)).clamp(0, 1),
          )
        : 1 -
              Curves.easeOut.transform(
                ((progress - arrive) / (1 - arrive)).clamp(0.0, 1.0),
              );

    // Toz / hava parçacıkları: her biri kendi turunda içeri çekilir.
    for (var i = 0; i < _count; i++) {
      final seed = (i * 0.618034) % 1;
      final cycle = 0.45 + 0.25 * seed;
      final t = ((progress + seed) % cycle) / cycle; // 0 → 1: dıştan ağza
      final k = Curves.easeInCubic.transform(t);
      final spread = (seed - 0.5) * 2.4; // yay boyunca açı
      final swirl = (1 - k) * 0.9 * (i.isEven ? 1 : -1);
      final ang = spread * (1 - k) + swirl;
      final dist = reach * (1 - k) * (0.75 + 0.25 * seed);
      // Tahta tarafı (-dir) yönünde, yay üzerinde.
      final radial = -dir * math.cos(ang) + side * math.sin(ang);
      final pos = c + radial * dist;
      final alpha = (power * (t < 0.15 ? t / 0.15 : 1) * (1 - k * 0.6)).clamp(
        0.0,
        1.0,
      );
      if (alpha <= 0.01) continue;
      if (i % 3 == 0) {
        // Hava çizgisi: ağza doğru uzanan kısa iz.
        final tail = pos + radial * (16 + 34 * k);
        canvas.drawLine(
          pos,
          tail,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.75 * alpha)
            ..strokeWidth = 4.0 * (1 - k * 0.5)
            ..strokeCap = StrokeCap.round,
        );
      } else {
        canvas.drawCircle(
          pos,
          (4.0 + 5.0 * seed) * (1 - k * 0.6),
          Paint()
            ..color = (i.isEven ? light : Colors.white).withValues(
              alpha: 0.85 * alpha,
            ),
        );
      }
    }

    // Ağızdaki dönen emiş halkası + emiş parıltısı.
    if (power > 0.02) {
      canvas.drawCircle(
        c,
        reach * 0.45,
        Paint()
          ..shader = RadialGradient(
            colors: [
              light.withValues(alpha: 0.7 * power),
              light.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: reach * 0.45)),
      );
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.85 * power);
      final rot = progress * math.pi * 10;
      for (var j = 0; j < 3; j++) {
        final rr = 14.0 + j * 10 + 4 * math.sin(progress * 30 + j);
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: rr),
          rot + j * 2.1,
          1.6,
          false,
          ring,
        );
      }
    }

    // Araç girince ağızda kısa parlama.
    final pop = (progress - arrive) / 0.18;
    if (pop > 0 && pop < 1) {
      final e = Curves.easeOut.transform(pop);
      canvas.drawCircle(
        c,
        12 + 40 * e,
        Paint()..color = light.withValues(alpha: 0.6 * (1 - e)),
      );
    }
  }

  @override
  bool shouldRepaint(_VacuumPainter old) => old.progress != progress;
}

class _PuffPainter extends CustomPainter {
  _PuffPainter({
    required this.progress,
    required this.color,
    required this.dir,
  });

  final double progress;
  final Color color;
  final Offset dir;

  // Sabit bulut dizilimi: (yan açılma, dışa ilerleme, yarıçap, gecikme).
  static const List<(double, double, double, double)> _puffs = [
    (0.0, 0.10, 15, 0.00),
    (-0.55, 0.20, 12, 0.05),
    (0.55, 0.22, 13, 0.08),
    (-0.30, 0.45, 11, 0.12),
    (0.35, 0.50, 10, 0.15),
    (-0.85, 0.35, 9, 0.18),
    (0.85, 0.30, 9, 0.20),
    (0.05, 0.70, 8, 0.25),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final light = Color.lerp(color, Colors.white, 0.45)!;
    final side = dir == Offset.zero ? null : Offset(-dir.dy, dir.dx);
    for (var i = 0; i < _puffs.length; i++) {
      final (lat, out, rad, delay) = _puffs[i];
      final p = ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (p <= 0) continue;
      final ease = Curves.easeOutCubic.transform(p);
      final fade = p < 0.6 ? 1.0 : 1 - (p - 0.6) / 0.4;
      final Offset pos;
      if (side == null) {
        final a = i / _puffs.length * 2 * math.pi;
        pos = c + Offset(math.cos(a), math.sin(a)) * (r * 0.6 * ease);
      } else {
        pos = c + (side * lat * r * 0.8 + dir * out * r) * ease;
      }
      final radius = rad * (0.5 + 0.9 * ease);
      canvas
        ..drawCircle(
          pos,
          radius,
          Paint()..color = light.withValues(alpha: 0.9 * fade),
        )
        // Bulutun üstünde beyaz parlak tepe.
        ..drawCircle(
          pos - Offset(radius * 0.3, radius * 0.3),
          radius * 0.45,
          Paint()..color = Colors.white.withValues(alpha: 0.7 * fade),
        );
    }
  }

  @override
  bool shouldRepaint(_PuffPainter old) => old.progress != progress;
}

/// Aracın arkasında kapıya doğru uzanan hız çizgileri (tahta içinde).
class _SpeedLines extends StatelessWidget {
  const _SpeedLines({
    required this.departure,
    required this.geo,
    required this.origin,
    super.key,
  });

  final _Departure departure;
  final BoardGeometry geo;
  final Offset origin;

  @override
  Widget build(BuildContext context) {
    final rect = geo.carRect(departure.car).shift(origin);
    final dir = _ExitFxLayerState._dirOf(departure.gate);
    // Aracın bulunduğu şerit, tahtanın o kenarına kadar.
    final board = Offset.zero & (geo.size + Offset(origin.dx, origin.dy) * 2);
    final lane = dir.dx != 0
        ? Rect.fromLTRB(board.left, rect.top, board.right, rect.bottom)
        : Rect.fromLTRB(rect.left, board.top, rect.right, board.bottom);
    return Positioned.fromRect(
      rect: lane,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: _ExitFxLayer.duration,
        builder: (context, v, _) => CustomPaint(
          painter: _LinesPainter(
            progress: v,
            dir: dir,
            start: dir.dx != 0
                ? (dir.dx < 0 ? rect.right : rect.left) - lane.left
                : (dir.dy < 0 ? rect.bottom : rect.top) - lane.top,
          ),
        ),
      ),
    );
  }
}

class _LinesPainter extends CustomPainter {
  _LinesPainter({
    required this.progress,
    required this.dir,
    required this.start,
  });

  final double progress;
  final Offset dir;

  /// Aracın arka kenarının şerit içindeki konumu (çıkış ekseninde).
  final double start;

  static const List<(double, double, double)> _lines = [
    // (şerit içi oran, uzunluk, gecikme)
    (0.30, 46, 0.10),
    (0.55, 30, 0.20),
    (0.72, 38, 0.30),
    (0.45, 22, 0.40),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final horizontal = dir.dx != 0;
    final lanePx = horizontal ? size.height : size.width;
    final axisLen = horizontal ? size.width : size.height;
    final sign = horizontal ? dir.dx : dir.dy;
    for (final (frac, len, delay) in _lines) {
      final p = ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      // Çizgi aracın arkasından kapıya doğru akar ve söner.
      final travel = Curves.easeInCubic.transform(p) * axisLen;
      var a = start + sign * travel;
      a = a.clamp(0.0, axisLen);
      final b = (a - sign * len * (1 - p)).clamp(0.0, axisLen);
      final cross = lanePx * frac;
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: 0.75 * (1 - p))
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      final p1 = horizontal ? Offset(a, cross) : Offset(cross, a);
      final p2 = horizontal ? Offset(b, cross) : Offset(cross, b);
      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(_LinesPainter old) => old.progress != progress;
}

/// Sihirli çubuk / renk kutusuyla kalkan yılan: yerinde beyaz parlar,
/// büyür ve solar.
class _VanishingSnake extends StatelessWidget {
  const _VanishingSnake({
    required this.car,
    required this.geo,
    required this.origin,
    super.key,
  });

  final CarView car;
  final BoardGeometry geo;
  final Offset origin;

  @override
  Widget build(BuildContext context) {
    final half = Offset(geo.cellSize / 2, geo.cellSize / 2);
    final points = [
      for (final (r, c) in car.body!) origin + geo.cellOrigin(r, c) + half,
    ];
    final center = points.reduce((a, b) => a + b) / points.length.toDouble();
    final busKey = 'van${car.id}';
    return Positioned.fill(
      child: _Bus3DClaim(
        id: busKey,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: _ExitFxLayer.duration,
          curve: Curves.easeOut,
          builder: (context, v, _) {
            // 3D: otobüs sahnede yerinde şişip yükselerek küçülür.
            if (_Bus3D.active.value) {
              return CustomPaint(
                painter: _SnakePainter(
                  points: points,
                  cell: geo.cellSize,
                  color: car.color,
                  busKey: busKey,
                  vanish: v,
                ),
              );
            }
            return Opacity(
              opacity: (1 - v).clamp(0, 1),
              child: Transform(
                alignment: Alignment.topLeft,
                transform: Matrix4.identity()
                  ..translateByDouble(center.dx, center.dy, 0, 1)
                  ..scaleByDouble(1 + 0.25 * v, 1 + 0.25 * v, 1, 1)
                  ..translateByDouble(-center.dx, -center.dy, 0, 1),
                child: CustomPaint(
                  painter: _SnakePainter(
                    points: points,
                    cell: geo.cellSize,
                    color: car.color,
                    glow: true,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// İki renkli aracın çerçevesi kapıda kalır: çerçeve rengi gövdeden
/// dışa doğru genişleyip parıldayarak söner.
class _ShellPeel extends StatelessWidget {
  const _ShellPeel({
    required this.car,
    required this.shell,
    required this.geo,
    required this.origin,
  });

  static const Duration duration = Duration(milliseconds: 700);

  final CarView car;
  final CarColor shell;
  final BoardGeometry geo;
  final Offset origin;

  @override
  Widget build(BuildContext context) {
    final half = Offset(geo.cellSize / 2, geo.cellSize / 2);
    final points = [
      for (final (r, c) in car.body!) origin + geo.cellOrigin(r, c) + half,
    ];
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: duration,
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => CustomPaint(
          size: Size.infinite,
          painter: _ShellPeelPainter(
            points: points,
            color: _ColorDot._fill(shell),
            cell: geo.cellSize,
            t: v,
          ),
        ),
      ),
    );
  }
}

class _ShellPeelPainter extends CustomPainter {
  _ShellPeelPainter({
    required this.points,
    required this.color,
    required this.cell,
    required this.t,
  });

  final List<Offset> points;
  final Color color;
  final double cell;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final k = cell / 46;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    if (points.length == 1) {
      path.addOval(Rect.fromCircle(center: points.first, radius: 0.1));
    }
    final fade = (1 - t).clamp(0.0, 1.0);
    Paint ring(double w, double alpha, {double blur = 0}) => Paint()
      ..color = color.withValues(alpha: alpha * fade)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null;
    // Dışa açılan halka: çerçeve gövdeden ayrılır.
    final w = (46 + 40 * t) * k;
    // Ayrı katman: içi oyulan halka yalnız kendini keser (tahtayı değil).
    canvas
      ..saveLayer(Offset.zero & size, Paint())
      ..drawPath(path, ring(w + 10 * k, 0.55, blur: 8 * k))
      ..drawPath(path, ring(w, 0.9))
      ..drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85 * fade)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (w - 8 * k).clamp(0, double.infinity)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..blendMode = BlendMode.dstOut,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_ShellPeelPainter old) => old.t != t;
}
