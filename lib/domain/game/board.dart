import 'package:traffic_tangle/domain/game/level.dart';
import 'package:traffic_tangle/domain/game/snake_route.dart';

/// Kapıya giden aracın kapıdaki durumu.
enum GateStatus {
  /// Renk tutuyor ve kapı açık — araç çıkar.
  open,

  /// Renk tutmuyor — araç geri döner, hamle sayılmaz.
  wrongColor,

  /// Renk tutuyor ama kilit koşulu sağlanmadı — araç geri döner.
  locked,
}

/// Aracın bir yöndeki kayma sınırı ve hattın sonundaki kapı.
class SlideLimit {
  const SlideLimit({required this.free, this.gate, this.status});

  /// O yönde boş hücre sayısı (başka araca / duvara kadar).
  final int free;

  /// Araç kenara kadar gidebiliyorsa ve hattın sonunda kapı varsa o kapı.
  final Gate? gate;
  final GateStatus? status;

  /// Bu yönde sürükleme kapıya kadar uzayabilir (çıkış ya da uyarı).
  bool get reachesGate => gate != null;
}

/// Tahtanın değişken durumu: araç konumları, çıkanlar, açılan kapılar,
/// çözülme sayaçları. [GameSession] ve [Solver] aynı kuralları buradan alır.
///
/// Konum: yatay araçta sol hücrenin sütunu, dikey araçta üst hücrenin satırı;
/// diğer koordinat bölüm verisinden sabittir.
class TrafficBoard {
  TrafficBoard(this.level)
    : pos = [
        for (final c in level.cars)
          c.axis == CarAxis.horizontal ? c.col : c.row,
      ],
      exited = List.filled(level.cars.length, false),
      thaw = [for (final c in level.cars) c.frozenFor],
      exitedByColor = {for (final c in CarColor.values) c: 0},
      openedGates = <int>{},
      bodies = [
        for (final c in level.cars) c.body == null ? null : [...c.body!],
      ],
      shells = [for (final c in level.cars) c.shell],
      _grid = List.filled(level.rows * level.cols, -1) {
    _rebuildGrid();
  }

  TrafficBoard._copy(TrafficBoard o)
    : level = o.level,
      pos = [...o.pos],
      exited = [...o.exited],
      thaw = [...o.thaw],
      exitedByColor = {...o.exitedByColor},
      openedGates = {...o.openedGates},
      bodies = [
        for (final b in o.bodies) b == null ? null : [...b],
      ],
      shells = [...o.shells],
      _grid = [...o._grid] {
    collected.addAll(o.collected);
  }

  final LevelDefinition level;
  final List<int> pos;
  final List<bool> exited;

  /// Donmuş aracın çözülmesi için kalan çıkış (0 = serbest).
  final List<int> thaw;
  final Map<CarColor, int> exitedByColor;

  /// Kilidi açılmış kapı kimlikleri (kilitsiz kapılar hep açıktır).
  final Set<int> openedGates;

  /// Yılan otobüslerin şu anki gövdesi (baştan kuyruğa); düz araçta null.
  final List<List<Cell>?> bodies;

  /// Henüz bırakılmamış dış çerçeve rengi (iki renkli araç); yoksa null.
  final List<CarColor?> shells;
  final List<int> _grid;

  /// Aracın şu an geçebileceği kapı rengi: önce çerçeve, sonra kendisi.
  CarColor colorOf(int car) => shells[car] ?? level.cars[car].color;

  /// Çerçeve bu kapıdan geçince bırakılır (araç tahtada kalır).
  bool hasShell(int car) => shells[car] != null;

  void peel(int car) => shells[car] = null;

  /// Yılanı [route] boyunca kapı ağzına yürütür (çözücü için).
  void walkRoute(int car, SnakeRoute route) {
    for (final cell in route.path) {
      moveSnake(car, cell, fromTail: route.fromTail);
    }
  }

  int get rows => level.rows;
  int get cols => level.cols;
  int get carCount => level.cars.length;

  // ignore: use_to_and_as_if_applicable — kopya, dönüşüm değil
  TrafficBoard copy() => TrafficBoard._copy(this);

  CarSpec spec(int car) => level.cars[car];

  final Set<Cell> collected = {};
  int get departures => exitedByColor.values.fold(0, (a, b) => a + b);
  int get countdown =>
      ((level.rule?.count ?? 0) - departures).clamp(0, carCount);
  bool concealed(int car) {
    final rule = level.rule;
    return rule != null &&
        (rule.car == car || rule.secondCar == car) &&
        (rule.kind == PuzzleKind.garage || rule.kind == PuzzleKind.mystery) &&
        countdown > 0;
  }

  bool isFrozen(int car) => thaw[car] > 0 || concealed(car);
  bool get barrierActive =>
      level.rule?.kind == PuzzleKind.barrier && countdown > 0;
  void collect(Cell cell) {
    final rule = level.rule;
    if (rule?.kind == PuzzleKind.gold && rule!.cells.contains(cell)) {
      collected.add(cell);
    }
  }

  /// Tahtada kalan araç sayısı.
  int get remaining => exited.where((e) => !e).length;

  bool get isCleared => exited.every((e) => e);

  /// Aracın sol üst hücresi (satır, sütun).
  (int, int) cellOf(int car) {
    final s = level.cars[car];
    final body = bodies[car];
    if (body != null) {
      var row = body.first.$1;
      var col = body.first.$2;
      for (final (r, c) in body) {
        if (r < row) row = r;
        if (c < col) col = c;
      }
      return (row, col);
    }
    return s.axis == CarAxis.horizontal ? (s.row, pos[car]) : (pos[car], s.col);
  }

  /// Hücredeki araç; boşsa -1, gri blok [block].
  int carAt(int row, int col) => _grid[row * cols + col];

  bool isGateOpen(Gate gate) {
    if (gate.lock != null && !openedGates.contains(gate.id)) return false;
    final rule = level.rule;
    if (rule == null || gate.id != rule.gate) return true;
    if (rule.kind == PuzzleKind.key) return exited[rule.car!];
    if (rule.kind == PuzzleKind.signal && departures.isEven) {
      // Son kullanılabilir renk kırmızıda kalmasın.
      for (var i = 0; i < carCount; i++) {
        if (!exited[i] &&
            !isFrozen(i) &&
            colorOf(i) != gate.color &&
            level.gates.any(
              (g) =>
                  g.color == colorOf(i) &&
                  (g.lock == null || openedGates.contains(g.id)),
            )) {
          return false;
        }
      }
    }
    return true;
  }

  /// Kilit koşulunun ilerlemesi (çıkan / gereken).
  int lockProgress(Gate gate) =>
      gate.lock == null ? 0 : exitedByColor[gate.lock!.color]!;

  /// Aracın hattının [direction] ucundaki kapı.
  Gate? gateAtEnd(int car, int direction) {
    final s = level.cars[car];
    final horizontal = s.axis == CarAxis.horizontal;
    final side = horizontal
        ? (direction > 0 ? GateSide.right : GateSide.left)
        : (direction > 0 ? GateSide.bottom : GateSide.top);
    final line = horizontal ? s.row : s.col;
    for (final g in level.gates) {
      if (g.side == side && g.index == line) return g;
    }
    return null;
  }

  /// [direction] (+1 sağ / aşağı, -1 sol / yukarı) yönünde boş hücre sayısı.
  int freeCells(int car, int direction) {
    final s = level.cars[car];
    if (s.isSnake) return 0; // yılan kaymaz; yalnız [snakeRoute] ile çıkar
    final horizontal = s.axis == CarAxis.horizontal;
    final span = horizontal ? cols : rows;
    var free = 0;
    var next = direction > 0 ? pos[car] + s.length : pos[car] - 1;
    while (next >= 0 && next < span) {
      final occupant = horizontal
          ? _grid[s.row * cols + next]
          : _grid[next * cols + s.col];
      if (occupant != -1) break;
      free++;
      next += direction;
    }
    return free;
  }

  /// Aracın bir yöndeki sınırı ve (kenara ulaşıyorsa) kapısı.
  SlideLimit limit(int car, int direction) {
    final free = freeCells(car, direction);
    final s = level.cars[car];
    if (s.isSnake) return const SlideLimit(free: 0);
    final span = s.axis == CarAxis.horizontal ? cols : rows;
    final edgeDistance = direction > 0 ? span - pos[car] - s.length : pos[car];
    if (free < edgeDistance) return SlideLimit(free: free);
    final gate = gateAtEnd(car, direction);
    if (gate == null) return SlideLimit(free: free);
    return SlideLimit(free: free, gate: gate, status: statusFor(car, gate));
  }

  GateStatus statusFor(int car, Gate gate) {
    if (gate.color != colorOf(car)) return GateStatus.wrongColor;
    return isGateOpen(gate) ? GateStatus.open : GateStatus.locked;
  }

  /// Araç şu an (yalnızca kayarak) kendi kapısından çıkabiliyorsa yön ve
  /// mesafe; donmuşsa ya da yol kapalıysa null.
  (int direction, int distance, Gate gate)? exitRoute(int car) {
    if (exited[car] || isFrozen(car) || level.cars[car].isSnake) return null;
    for (final direction in const [-1, 1]) {
      final l = limit(car, direction);
      if (l.status == GateStatus.open) return (direction, l.free, l.gate!);
    }
    return null;
  }

  /// Yılan otobüsün kendi kapısına kıvrılarak gidebileceği en kısa yol;
  /// donmuşsa, yılan değilse ya da yol kapalıysa null.
  SnakeRoute? snakeRoute(int car) {
    final s = level.cars[car];
    if (!s.isSnake || exited[car] || isFrozen(car)) return null;
    return SnakeRules.route(
      rows: rows,
      cols: cols,
      body: bodies[car]!,
      color: colorOf(car),
      openGates: level.gates.where(isGateOpen),
      isFree: (r, c) => _grid[r * cols + c] == -1,
    );
  }

  /// Yılanın bir ucunun ([fromTail]) bir adım gidebileceği komşu boş
  /// hücreler.
  List<Cell> snakeSteps(int car, {required bool fromTail}) {
    final body = bodies[car]!;
    final (r, c) = fromTail ? body.last : body.first;
    return [
      for (final (dr, dc) in const [(0, 1), (1, 0), (0, -1), (-1, 0)])
        if (r + dr >= 0 &&
            c + dc >= 0 &&
            r + dr < rows &&
            c + dc < cols &&
            _grid[(r + dr) * cols + c + dc] == -1)
          (r + dr, c + dc),
    ];
  }

  /// Yılanın ucu ([fromTail]) [cell]'e girer; gövde arkasından gelir.
  /// (Yol kontrolü çağıranda: komşu ve boş olmalı.)
  void moveSnake(int car, Cell cell, {required bool fromTail}) {
    collect(cell);
    _paint(car, -1);
    final body = bodies[car]!;
    if (fromTail) {
      body
        ..removeAt(0)
        ..add(cell);
    } else {
      body
        ..removeLast()
        ..insert(0, cell);
    }
    _paint(car, car);
  }

  /// Yılan ucunun bulunduğu kenar hücresinin [outward] yönündeki kapısı.
  Gate? snakeGateAt(int car, Cell outward, {required bool fromTail}) {
    final body = bodies[car]!;
    final end = fromTail ? body.last : body.first;
    for (final g in level.gates) {
      if (SnakeRules.gateCell(g, rows, cols) == end &&
          SnakeRules.outward(g.side) == outward) {
        return g;
      }
    }
    return null;
  }

  /// Yılan ucunun bulunduğu kenar hücresindeki, kendi rengine açık kapı.
  Gate? openSnakeGateAtEnd(int car, {required bool fromTail}) {
    final body = bodies[car]!;
    final end = fromTail ? body.last : body.first;
    for (final g in level.gates) {
      if (SnakeRules.gateCell(g, rows, cols) == end &&
          statusFor(car, g) == GateStatus.open) {
        return g;
      }
    }
    return null;
  }

  /// Aracı [delta] hücre kaydırır (yol kontrolü çağıranda).
  void move(int car, int delta) {
    _paint(car, -1);
    pos[car] += delta;
    _paint(car, car);
  }

  /// Aracı tahtadan çıkarır; açılan kapıları ve çözülen araçları döner.
  ({List<Gate> opened, List<int> thawed}) remove(int car) {
    _paint(car, -1);
    exited[car] = true;
    final color = level.cars[car].color;
    exitedByColor[color] = exitedByColor[color]! + 1;
    if (level.rule case PuzzleRule(
      kind: PuzzleKind.barrier,
      :final count,
      :final cells,
    ) when departures == count) {
      for (final (r, c) in cells) {
        if (carAt(r, c) == block) _grid[r * cols + c] = -1;
      }
    }
    final opened = <Gate>[];
    if (level.rule case PuzzleRule(
      kind: PuzzleKind.key,
      car: final id,
      :final gate,
    ) when car == id) {
      opened.add(level.gates.firstWhere((g) => g.id == gate));
    }
    for (final g in level.gates) {
      final lock = g.lock;
      if (lock == null || openedGates.contains(g.id)) continue;
      if (exitedByColor[lock.color]! >= lock.count) {
        openedGates.add(g.id);
        opened.add(g);
      }
    }
    final thawed = <int>[];
    for (var i = 0; i < thaw.length; i++) {
      if (exited[i] || thaw[i] == 0) continue;
      thaw[i]--;
      if (thaw[i] == 0) thawed.add(i);
    }
    return (opened: opened, thawed: thawed);
  }

  void _paint(int car, int value) {
    if (exited[car]) return;
    final s = level.cars[car];
    final body = bodies[car];
    if (body != null) {
      for (final (r, c) in body) {
        _grid[r * cols + c] = value;
      }
      return;
    }
    final horizontal = s.axis == CarAxis.horizontal;
    for (var i = 0; i < s.length; i++) {
      final idx = horizontal
          ? s.row * cols + pos[car] + i
          : (pos[car] + i) * cols + s.col;
      _grid[idx] = value;
    }
  }

  /// Gri engel bloğunun ızgara değeri.
  static const int block = -2;

  void _rebuildGrid() {
    _grid.fillRange(0, _grid.length, -1);
    for (final (r, c) in [
      ...level.blocks,
      ...level.holes,
      if (barrierActive) ...level.rule!.cells,
    ]) {
      _grid[r * cols + c] = block;
    }
    for (var i = 0; i < carCount; i++) {
      _paint(i, i);
    }
  }

  /// Kayıt (SavedGame.board içinde).
  Map<String, dynamic> toJson() => {
    'pos': pos,
    if (collected.isNotEmpty)
      'gold': [for (final (r, c) in collected) r * cols + c],
    'exited': [
      for (var i = 0; i < carCount; i++)
        if (exited[i]) i,
    ],
    'thaw': thaw,
    'opened': openedGates.toList()..sort(),
    'peeled': [
      for (var i = 0; i < carCount; i++)
        if (level.cars[i].shell != null && shells[i] == null) i,
    ],
    'bodies': {
      for (var i = 0; i < carCount; i++)
        if (bodies[i] != null)
          '$i': [
            for (final (r, c) in bodies[i]!) [r, c],
          ],
    },
  };

  /// Kayıttan geri yükler.
  void restore(Map<String, dynamic> json) {
    collected.clear();
    for (final id in (json['gold'] as List<dynamic>? ?? const []).cast<int>()) {
      collect((id ~/ cols, id % cols));
    }
    final p = (json['pos'] as List<dynamic>).cast<int>();
    final t = (json['thaw'] as List<dynamic>).cast<int>();
    for (var i = 0; i < carCount; i++) {
      pos[i] = p[i];
      thaw[i] = t[i];
      exited[i] = false;
    }
    for (final c in CarColor.values) {
      exitedByColor[c] = 0;
    }
    for (final i in (json['exited'] as List<dynamic>).cast<int>()) {
      exited[i] = true;
      final color = level.cars[i].color;
      exitedByColor[color] = exitedByColor[color]! + 1;
    }
    openedGates
      ..clear()
      ..addAll((json['opened'] as List<dynamic>).cast<int>());
    final peeled = (json['peeled'] as List<dynamic>? ?? const []).cast<int>();
    for (var i = 0; i < carCount; i++) {
      shells[i] = peeled.contains(i) ? null : level.cars[i].shell;
    }
    final saved = json['bodies'] as Map<String, dynamic>? ?? const {};
    for (var i = 0; i < carCount; i++) {
      final spec = level.cars[i].body;
      if (spec == null) continue;
      final b = saved['$i'] as List<dynamic>?;
      bodies[i] = b == null
          ? [...spec]
          : [
              for (final c in b) ((c as List<dynamic>)[0] as int, c[1] as int),
            ];
    }
    _rebuildGrid();
  }

  /// Çözücü için durum anahtarı (yalnızca konumlar — aşama içinde çıkanlar
  /// ve kilitler sabittir).
  String get positionKey => String.fromCharCodes([
    for (var i = 0; i < carCount; i++)
      if (bodies[i] case final body?)
        for (final (r, c) in body) r * cols + c + 48
      else
        pos[i] + 48,
    for (var i = 0; i < carCount; i++)
      if (level.cars[i].shell != null) shells[i] == null ? 33 : 34,
  ]);
}
