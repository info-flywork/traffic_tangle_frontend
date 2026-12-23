import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/domain/game/board.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/game/game_events.dart';
import 'package:traffic_tangle/domain/game/game_snapshot.dart';
import 'package:traffic_tangle/domain/game/level.dart';
import 'package:traffic_tangle/domain/game/level_clock.dart';
import 'package:traffic_tangle/domain/game/snake_route.dart';
import 'package:traffic_tangle/domain/game/solver.dart';

/// Oyuncunun hamlesi: aracı kendi ekseninde [cells] hücre kaydır (+ sağ /
/// aşağı, - sol / yukarı). Kapıya kadar boş yolun ötesine giden değer çıkış
/// denemesidir; kapı yoksa araç duvarda durur.
class SlideMove extends Equatable {
  const SlideMove(this.car, this.cells);

  final int car;
  final int cells;

  @override
  List<Object?> get props => [car, cells];
}

/// Hamlenin sonucu.
class MoveOutcome extends Equatable {
  const MoveOutcome(this.events, {this.movesSpent = 0});

  final List<GameEvent> events;

  /// Bu hamlede düşen hamle (yeni hücre + çıkış).
  final int movesSpent;

  bool get rejected => events.length == 1 && events.first is MoveRejected;

  bool get cleared => events.any((e) => e is LevelCleared);

  @override
  List<Object?> get props => [events, movesSpent];
}

/// Bir bölümün kuralları ve durumu. Saf Dart: zaman [advanceTime] ile,
/// güçlendiriciler metotla gelir; ses / coin / kayıt BLoC'ta.
class GameSession {
  GameSession(this.level, {this.solver = const Solver()})
    : _board = TrafficBoard(level),
      clock = LevelClock(level.timeLimitSeconds.toDouble());

  /// Kayıtlı yarım bölümden (SavedGame.board).
  factory GameSession.fromJson(
    LevelDefinition level,
    Map<String, dynamic> json,
  ) {
    final session = GameSession(level);
    session._board.restore(json['board'] as Map<String, dynamic>);
    session.clock.restore(json['clock'] as Map<String, dynamic>);
    session
      .._movesUsed = json['moves'] as int
      .._bonusMoves = json['bonus_moves'] as int? ?? 0
      .._lowMovesWarned = json['low_moves_warned'] as bool? ?? false
      .._adContinueUsed = json['ad_continue_used'] as bool? ?? false;
    return session;
  }

  final LevelDefinition level;
  final TrafficBoard _board;
  final Solver solver;

  /// Geri sayım; kontrolcü [advanceTime] ile ilerletir.
  final LevelClock clock;

  int _movesUsed = 0;
  int _bonusMoves = 0;
  bool _lowMovesWarned = false;
  bool _adContinueUsed = false;
  SessionStatus _status = SessionStatus.playing;
  GameHint? _hint;
  int? _onlyCar;

  int get movesUsed => _movesUsed;

  /// Bu denemede reklam izleyip devam etme hakkı kullanıldı mı (yarım
  /// kayıttan dönünce de geçerli; yeni oturumda hak yenilenir).
  bool get adContinueUsed => _adContinueUsed;

  void markAdContinueUsed() => _adContinueUsed = true;

  /// Hamle sınırı kaldırıldı: bölümler yalnız süreyle biter (null = sınırsız).
  int? get moveLimit => null;

  int? get movesLeft {
    final limit = moveLimit;
    return limit == null ? null : (limit - _movesUsed).clamp(0, limit);
  }

  SessionStatus get status => _status;

  bool get isPlaying => _status == SessionStatus.playing;

  Set<Cell> get collectedGold => Set.unmodifiable(_board.collected);
  int get countdown => _board.countdown;
  bool concealed(int car) => _board.concealed(car);
  int get carsLeft => _board.remaining;

  int get carsExited => level.cars.length - _board.remaining;

  GameHint? get hint => _hint;

  /// Öğretici: yalnızca bu araç sürüklenebilir (null = hepsi).
  int? get onlyCar => _onlyCar;

  void restrictTo(int? car) => _onlyCar = car;

  /// Sürükleme sınırı: [direction] yönünde boş hücre ve (kenara
  /// ulaşılıyorsa) kapı ile durumu. Görünüm sürüklemeyi buna göre sınırlar.
  SlideLimit limitOf(int car, int direction) => _board.limit(car, direction);

  bool canDrag(int car) =>
      isPlaying &&
      _valid(car) &&
      !_board.isFrozen(car) &&
      (_onlyCar == null || _onlyCar == car);

  /// Hamle oyna.
  MoveOutcome play(SlideMove move) {
    final car = move.car;
    final reject = _rejectFor(car);
    if (reject != null) return MoveOutcome([MoveRejected(car, reject)]);
    if (move.cells == 0) {
      return MoveOutcome([MoveRejected(car, RejectReason.blocked)]);
    }
    if (level.cars[car].isSnake) return _playSnake(car);
    final direction = move.cells.sign;
    final want = move.cells.abs();
    final limit = _board.limit(car, direction);
    if (want > limit.free && limit.reachesGate) {
      final gate = limit.gate!;
      switch (limit.status!) {
        case GateStatus.wrongColor:
          return MoveOutcome([WrongGate(car, level.cars[car].color, gate)]);
        case GateStatus.locked:
          return MoveOutcome([
            GateLockedHit(car, gate, _board.lockProgress(gate)),
          ]);
        case GateStatus.open:
          return _exitThroughGate(car, limit.free, gate);
      }
    }
    final cells = want > limit.free ? limit.free : want;
    if (cells == 0) {
      return MoveOutcome([MoveRejected(car, RejectReason.blocked)]);
    }
    _board.move(car, cells * direction);
    _hint = null;
    final events = <GameEvent>[CarMoved(car, cells * direction)];
    _spend(cells, events);
    return MoveOutcome(events, movesSpent: cells);
  }

  /// Yılan otobüs: her dokunuş / sürükleme çıkış denemesi. Yol varsa
  /// kıvrılarak kapıdan çıkar (yol uzunluğu + 1 hamle), yoksa reddedilir.
  MoveOutcome _playSnake(int car) {
    final route = _board.snakeRoute(car);
    if (route == null) {
      return MoveOutcome([MoveRejected(car, RejectReason.blocked)]);
    }
    final events = <GameEvent>[];
    _hint = null;
    if (_board.hasShell(car)) {
      // Çerçeveli: kapı ağzına yürür, çerçeveyi bırakır, tahtada kalır.
      _board.walkRoute(car, route);
      if (route.path.isNotEmpty) events.add(CarMoved(car, route.path.length));
    }
    route.path.forEach(_board.collect);
    _passGate(car, route.gate, events);
    final spent = route.path.length + 1;
    _spend(spent, events);
    return MoveOutcome(events, movesSpent: spent);
  }

  /// Yılan adımı: ucu ([fromTail]) komşu hücreye girer, gövde izler.
  /// Hücre tahta dışındaysa uç kenardaki kapıdan çıkmayı dener.
  MoveOutcome playSnakeStep(int car, Cell cell, {required bool fromTail}) {
    final reject = _rejectFor(car);
    if (reject != null) return MoveOutcome([MoveRejected(car, reject)]);
    final body = _board.bodies[car];
    if (body == null) {
      return MoveOutcome([MoveRejected(car, RejectReason.unknownCar)]);
    }
    final end = fromTail ? body.last : body.first;
    final step = (cell.$1 - end.$1, cell.$2 - end.$2);
    if (step.$1.abs() + step.$2.abs() != 1) {
      return MoveOutcome([MoveRejected(car, RejectReason.blocked)]);
    }
    final (r, c) = cell;
    final inside = r >= 0 && c >= 0 && r < level.rows && c < level.cols;
    if (inside) {
      if (_board.carAt(r, c) != -1) {
        return MoveOutcome([MoveRejected(car, RejectReason.blocked)]);
      }
      _board.moveSnake(car, cell, fromTail: fromTail);
      _hint = null;
      final events = <GameEvent>[CarMoved(car, 1)];
      // Uç kendi rengindeki açık kapının ağzına geldiyse yılan kendiliğinden
      // çıkar (oyuncu kapıdan dışarı ayrıca sürüklemek zorunda kalmaz).
      final autoGate = _board.openSnakeGateAtEnd(car, fromTail: fromTail);
      if (autoGate != null) _passGate(car, autoGate, events);
      _spend(1, events);
      return MoveOutcome(events, movesSpent: 1);
    }
    final gate = _board.snakeGateAt(car, step, fromTail: fromTail);
    if (gate == null) {
      return MoveOutcome([MoveRejected(car, RejectReason.blocked)]);
    }
    switch (_board.statusFor(car, gate)) {
      case GateStatus.wrongColor:
        return MoveOutcome([WrongGate(car, level.cars[car].color, gate)]);
      case GateStatus.locked:
        return MoveOutcome([
          GateLockedHit(car, gate, _board.lockProgress(gate)),
        ]);
      case GateStatus.open:
        final events = <GameEvent>[];
        _hint = null;
        _passGate(car, gate, events);
        _spend(1, events);
        return MoveOutcome(events, movesSpent: 1);
    }
  }

  /// Yılan kapıdan geçer: çerçevesi varsa yalnız çerçeveyi bırakır, yoksa
  /// tahtadan çıkar.
  void _passGate(int car, Gate gate, List<GameEvent> events) {
    if (_board.hasShell(car)) {
      final shell = _board.colorOf(car);
      _board.peel(car);
      events.add(ShellPeeled(car: car, shell: shell, gate: gate));
      return;
    }
    _remove(car, ExitKind.gate, gate, events);
  }

  /// Yılanın ucunun adım atabileceği boş komşular (görünüm için).
  List<Cell> snakeStepsOf(int car, {required bool fromTail}) =>
      _board.snakeSteps(car, fromTail: fromTail);

  bool isWrongSnakeGate(int car, Cell outward, {required bool fromTail}) {
    final gate = _board.snakeGateAt(car, outward, fromTail: fromTail);
    return gate != null && _board.statusFor(car, gate) == GateStatus.wrongColor;
  }

  /// Yılan otobüsün şu anki çıkış yolu (görünüm çarpma yönü için).
  SnakeRoute? snakeRouteOf(int car) => _board.snakeRoute(car);

  MoveOutcome _exitThroughGate(int car, int distance, Gate gate) {
    final events = <GameEvent>[];
    if (distance > 0) {
      _board.move(car, distance * gate.side.direction);
      events.add(CarMoved(car, distance * gate.side.direction));
    }
    _hint = null;
    _remove(car, ExitKind.gate, gate, events);
    _spend(distance + 1, events);
    return MoveOutcome(events, movesSpent: distance + 1);
  }

  /// Sihirli Çubuk: dokunulan araç (donmuş dahil) uçar, çıkmış sayılır.
  /// Stok BLoC / repository'de.
  MoveOutcome useMagicWand(int car) {
    if (!isPlaying) {
      return MoveOutcome([MoveRejected(car, RejectReason.notPlaying)]);
    }
    if (!_valid(car) || concealed(car)) {
      return MoveOutcome([MoveRejected(car, RejectReason.unknownCar)]);
    }
    final events = <GameEvent>[];
    _hint = null;
    _remove(car, ExitKind.magicWand, null, events);
    _checkCleared(events);
    return MoveOutcome(events);
  }

  /// Renk Kutusu hedefleri: o renkteki donmamış araçlar.
  List<int> colorBoxTargets(CarColor color) => [
    for (var i = 0; i < level.cars.length; i++)
      if (_valid(i) && !_board.isFrozen(i) && level.cars[i].color == color) i,
  ];

  /// Renk Kutusu: seçilen renkteki bütün (donmamış) araçlar kutuya uçar.
  /// Hedef yoksa reddedilir — BLoC coin düşmeden önce [colorBoxTargets]'a
  /// bakar.
  MoveOutcome useColorBox(CarColor color) {
    if (!isPlaying) {
      return const MoveOutcome([MoveRejected(null, RejectReason.notPlaying)]);
    }
    final targets = colorBoxTargets(color);
    if (targets.isEmpty) {
      return const MoveOutcome([MoveRejected(null, RejectReason.noTarget)]);
    }
    final events = <GameEvent>[];
    _hint = null;
    for (final car in targets) {
      // Önceki çıkışla çözülen araç da aynı renkteyse kutuya gider.
      if (_valid(car)) _remove(car, ExitKind.colorBox, null, events);
    }
    _checkCleared(events);
    return MoveOutcome(events);
  }

  /// Süreyi Dondur: sayaç [GameConfig.freezeSeconds] durur.
  List<GameEvent> freezeTime() {
    if (!isPlaying) return const [];
    clock.freeze(GameConfig.freezeSeconds);
    return const [TimeFrozen(GameConfig.freezeSeconds)];
  }

  /// Kısıtlı oturumda (öğretici) ipucu yalnız izin verilen araca verilir.
  SolverStep? _hintStep() {
    final only = _onlyCar;
    final step = solver.firstStep(_board);
    if (only == null || step == null || step.car == only) return step;
    // Öğretici yılanı: kapıya giden yol varsa onu göster.
    final snake = _board.snakeRoute(only);
    if (snake != null) {
      return ExitStep(
        only,
        snake.gate.side.direction,
        snake.path.length,
        snake.gate,
      );
    }
    final route = _board.exitRoute(only);
    if (route != null) {
      final (direction, distance, gate) = route;
      return ExitStep(only, direction, distance, gate);
    }
    for (final direction in const [-1, 1]) {
      final free = _board.freeCells(only, direction);
      if (free > 0) return SlideStep(only, direction);
    }
    return null;
  }

  /// İpucu bul (coin düşmeden önce). Çözüm yoksa null → "ipucu yok".
  GameHint? findHint() {
    if (!isPlaying) return null;
    final step = _hintStep();
    if (step == null) return null;
    final spec = level.cars[step.car];
    final (direction, cells, exits, gate) = switch (step) {
      ExitStep(:final direction, :final distance, :final gate) => (
        direction,
        distance,
        true,
        gate,
      ),
      SlideStep(:final delta) => (
        delta.sign,
        delta.abs(),
        false,
        _ownGate(step.car),
      ),
      SnakeStep() => (0, 1, false, null),
    };
    final horizontal = spec.axis == CarAxis.horizontal;
    return GameHint(
      car: step.car,
      color: spec.color,
      direction: step is SnakeStep
          ? _snakeHintDirection(step)
          : spec.isSnake && gate != null
          ? switch (gate.side) {
              GateSide.left => HintDirection.left,
              GateSide.right => HintDirection.right,
              GateSide.top => HintDirection.up,
              GateSide.bottom => HintDirection.down,
            }
          : horizontal
          ? (direction < 0 ? HintDirection.left : HintDirection.right)
          : (direction < 0 ? HintDirection.up : HintDirection.down),
      cells: cells,
      exits: exits,
      gate: gate,
    );
  }

  /// Bulunan ipucunu göster (bir sonraki hamleye kadar).
  void showHint(GameHint hint) => _hint = hint;

  void clearHint() => _hint = null;

  /// Saati ilerletir (kontrolcü her karede çağırır).
  List<GameEvent> advanceTime(double dt) {
    if (!isPlaying) return const [];
    final events = clock.advance(dt);
    if (clock.isUp) {
      _status = SessionStatus.outOfTime;
      return [...events, TimeUp(carsLeft)];
    }
    return events;
  }

  /// "+15 saniye satın al": süre eklenir, aynı tahtada devam.
  void addTime([double seconds = GameConfig.extraTimeSeconds]) {
    clock.addTime(seconds);
    if (_status == SessionStatus.outOfTime) _status = SessionStatus.playing;
  }

  /// "+5 hamle": hamle eklenir, aynı tahtada devam.
  void addMoves([int moves = GameConfig.extraMoves]) {
    _bonusMoves += moves;
    if (_status == SessionStatus.outOfMoves) _status = SessionStatus.playing;
  }

  GameSnapshot get snapshot {
    final total = level.carsByColor;
    return GameSnapshot(
      levelNumber: level.number,
      rows: level.rows,
      cols: level.cols,
      cars: [
        for (var i = 0; i < level.cars.length; i++)
          if (!_board.exited[i]) _carView(i),
      ],
      gates: [
        for (final g in level.gates)
          GateView(
            gate: g,
            isOpen: _board.isGateOpen(g),
            lockProgress: _board.lockProgress(g),
          ),
      ],
      exitedByColor: {for (final c in total.keys) c: _board.exitedByColor[c]!},
      totalByColor: total,
      movesUsed: _movesUsed,
      moveLimit: moveLimit,
      timeLeft: clock.remaining,
      timeTotal: clock.total,
      frozenFor: clock.frozenFor,
      status: _status,
      hint: _hint,
    );
  }

  /// SavedGame.board için.
  Map<String, dynamic> toJson() => {
    'level': level.number,
    'board': _board.toJson(),
    'clock': clock.toJson(),
    'moves': _movesUsed,
    'bonus_moves': _bonusMoves,
    'low_moves_warned': _lowMovesWarned,
    'ad_continue_used': _adContinueUsed,
  };

  CarView _carView(int i) {
    final (row, col) = _board.cellOf(i);
    final spec = level.cars[i];
    return CarView(
      id: i,
      color: spec.color,
      axis: spec.axis,
      row: row,
      col: col,
      thawIn: concealed(i) ? countdown : _board.thaw[i],
      body: _board.bodies[i] == null ? null : [..._board.bodies[i]!],
      shell: _board.shells[i],
    );
  }

  HintDirection _snakeHintDirection(SnakeStep step) {
    final body = _board.bodies[step.car]!;
    final end = step.fromTail ? body.last : body.first;
    final dr = step.cell.$1 - end.$1;
    final dc = step.cell.$2 - end.$2;
    if (dr < 0) return HintDirection.up;
    if (dr > 0) return HintDirection.down;
    return dc < 0 ? HintDirection.left : HintDirection.right;
  }

  bool _valid(int car) =>
      car >= 0 && car < level.cars.length && !_board.exited[car];

  RejectReason? _rejectFor(int car) {
    if (!isPlaying) return RejectReason.notPlaying;
    if (!_valid(car)) return RejectReason.unknownCar;
    if (_onlyCar != null && _onlyCar != car) {
      return RejectReason.tutorialLocked;
    }
    if (_board.isFrozen(car)) return RejectReason.frozen;
    return null;
  }

  Gate? _ownGate(int car) {
    for (final direction in const [-1, 1]) {
      final gate = _board.gateAtEnd(car, direction);
      if (gate != null && gate.color == level.cars[car].color) return gate;
    }
    return null;
  }

  void _remove(int car, ExitKind kind, Gate? gate, List<GameEvent> events) {
    final color = level.cars[car].color;
    final effects = _board.remove(car);
    events.add(CarExited(car: car, color: color, kind: kind, gate: gate));
    for (final g in effects.opened) {
      events.add(GateOpened(g));
    }
    for (final t in effects.thawed) {
      events.add(CarThawed(t, level.cars[t].color));
    }
  }

  void _spend(int moves, List<GameEvent> events) {
    _movesUsed += moves;
    if (_checkCleared(events)) return;
    final left = movesLeft;
    if (left == null) return;
    if (left <= 0) {
      _status = SessionStatus.outOfMoves;
      events.add(OutOfMoves(carsLeft));
    } else if (!_lowMovesWarned && left <= GameConfig.lowMovesThreshold) {
      _lowMovesWarned = true;
      events.add(LowMoves(left));
    }
  }

  bool _checkCleared(List<GameEvent> events) {
    if (!_board.isCleared) return false;
    _status = SessionStatus.cleared;
    events.add(LevelCleared(_movesUsed));
    return true;
  }
}
