import 'dart:math' as math;

import 'package:traffic_tangle/domain/game/board.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/game/level.dart';
import 'package:traffic_tangle/domain/game/seeded_random.dart';
import 'package:traffic_tangle/domain/game/solver.dart';

/// Bölümün zorluğu. İlk bölümler kolay; sonra her bölüm tohumlu rastgele
/// kolay / normal / zor gelir, ilerledikçe zor bölümlerin payı artar.
enum LevelTier { easy, normal, hard }

/// Bölümün üretim ölçüleri (zorluktan; tahta boyutu da zorluğa göre).
class LevelSpec {
  const LevelSpec({
    required this.size,
    required this.cars,
    this.frozen = 0,
    this.locks = 0,
    this.targetPhases = 0,
    this.snakes = 0,
    this.blocks = 0,
    this.shells = 0,
    this.tier = LevelTier.normal,
  });

  factory LevelSpec.of(int level) {
    final tier = tierFor(level);
    final size = sizeFor(level, tier);
    final cap = GameConfig.snakeCapFor(size);
    final factor = switch (tier) {
      LevelTier.easy => 0.65,
      LevelTier.normal => 0.75,
      LevelTier.hard => 1.0,
    };
    var cars = (cap * factor).round().clamp(2, cap);
    // Dünya 1'in başı: 2 araçtan yavaş yavaş.
    if (level <= 12) cars = 6 + level ~/ 6;
    // Sonrasında kolay bölüm de çok boş gelmesin: en az 4 araç, ilerledikçe
    // 5 ve 6.
    if (level > 12) {
      cars = math.max(cars, math.min(7 + (level - 12) ~/ 20, 14));
    }
    final blocks = switch (tier) {
      LevelTier.easy => 0,
      LevelTier.normal => level >= 15 ? 1 : 0,
      LevelTier.hard => level < 10 ? 0 : (size >= 7 ? 2 : 1),
    };
    return LevelSpec(
      size: fitSize(cars, blocks, emptyFor(tier)),
      cars: cars,
      frozen: tier == LevelTier.easy
          ? 0
          : math.min(GameConfig.frozenCountFor(level), cars - 1),
      locks: tier == LevelTier.easy ? 0 : GameConfig.lockCountFor(level),
      targetPhases: switch (tier) {
        // Kolayda da en az bir "önce yer aç" adımı olsun.
        LevelTier.easy => 1,
        LevelTier.normal => level <= GameConfig.easyUntilLevel ? 0 : 1,
        LevelTier.hard => 2 + level ~/ 60,
      },
      snakes: cars,
      blocks: blocks,
      shells: GameConfig.twoColorCountFor(level),
      tier: tier,
    );
  }

  /// Araçlara göre tahta: yılanlar tahtayı doldurur, yalnız
  /// [empty] kare boş kalır (ortalama gövde ≥ 3,5 hücre).
  static int fitSize(int cars, int blocks, int empty) {
    // En küçük tahta 6×6: hücreler küçük, yılanlar devasa görünmez.
    for (var s = 6; s < 8; s++) {
      if (s * s - blocks - empty >= cars * 3.5) return s;
    }
    return 8;
  }

  /// Bölümün zorluğu: B2–B8 kolay, her 10. bölüm zor, dünyanın ilk bölümü
  /// kolay; diğerleri tohumlu rastgele (ilerledikçe zor olasılığı artar).
  static LevelTier tierFor(int level) {
    if (level <= 8) return LevelTier.easy;
    if (level % 10 == 0) return LevelTier.hard;
    if ((level - 1) % GameConfig.levelsPerWorld == 0) return LevelTier.easy;
    final p = level / GameConfig.levelCount;
    final roll = SeededRandom(GameConfig.seedFor(level) ^ 0x5bd1).nextInt(100);
    final easy = (45 - 30 * p).round();
    final hard = (15 + 40 * p).round();
    if (roll < easy) return LevelTier.easy;
    if (roll >= 100 - hard) return LevelTier.hard;
    return LevelTier.normal;
  }

  /// Tahta boyutu zorluğa göre (5×5 … 8×8), oyun ilerledikçe büyür.
  static int sizeFor(int level, LevelTier tier) {
    final grow = level >= 60 ? 1 : 0;
    return switch (tier) {
      LevelTier.easy => 5 + grow,
      LevelTier.normal => 6 + grow,
      LevelTier.hard => level < 20 ? 6 : (level < 100 ? 7 : 8),
    };
  }

  final int size;
  final int cars;
  final int frozen;
  final int locks;
  final int targetPhases;

  /// Yılan otobüs sayısı ([cars] içinde).
  final int snakes;

  /// Sabit gri engel sayısı.
  final int blocks;

  /// İki renkli (dış çerçeveli) araç sayısı.
  final int shells;
  final LevelTier tier;

  /// Yılanlarla dolmayan kare sayısı (zorluğa göre).
  int get emptyCells => emptyFor(tier);

  static int emptyFor(LevelTier tier) => switch (tier) {
    LevelTier.easy => GameConfig.emptyCellsEasy,
    LevelTier.normal => GameConfig.emptyCellsNormal,
    LevelTier.hard => GameConfig.emptyCellsHard,
  };
}

/// Tohumlu bölüm üretici. Her deneme: kapılar → her araç kendi renginde bir
/// kapının hattına (yatay kapı → satır, dikey kapı → sütun) → donmuş araç ve
/// kilit → çözücüyle doğrulama. Çözümsüz düzen hiç seçilmez; çözülebilenler
/// arasından zorluk hedefine en yakını seçilir.
///
/// Uygulama bölümleri `assets/levels/levels.json`'dan okur (bkz.
/// `tool/generate_levels.dart`); üretici cihazda çalışmaz.
class LevelGenerator {
  const LevelGenerator({this.solver = const Solver()});

  final Solver solver;

  /// [level] numaralı bölüm (elle tanımlıysa o).
  LevelDefinition generate(int level) {
    final handmade = HandmadeLevels.byNumber[level];
    if (handmade != null) {
      return _finish(handmade, solver.solve(_board(handmade))!);
    }
    var spec = LevelSpec.of(level);
    // Önce şekilli tahta (birkaç şekil denenir), olmazsa düz tahta.
    if (level >= firstShapedLevel) {
      for (var v = 0; v < 16; v++) {
        final found = _search(level, spec, v);
        if (found != null) return _finish(found.$1, found.$2);
      }
    }
    while (true) {
      final found = _search(level, spec, -1);
      if (found != null) return _finish(found.$1, found.$2);
      // Bu ölçülerle çözülebilir düzen çıkmadı: önce buz, sonra kilit, sonra
      // araç sayısı bir azaltılır (çözümsüz bölüm hiç yayımlanmaz).
      if (spec.cars <= 4 && level > 1) {
        throw StateError('bölüm $level üretilemedi');
      }
      final cars = spec.frozen > 0 || spec.locks > 0
          ? spec.cars
          : spec.cars - 1;
      spec = LevelSpec(
        size: LevelSpec.fitSize(cars, spec.blocks, spec.emptyCells),
        cars: cars,
        frozen: spec.frozen > 0 ? spec.frozen - 1 : 0,
        locks: spec.frozen == 0 && spec.locks > 0 ? spec.locks - 1 : spec.locks,
        targetPhases: spec.targetPhases,
        snakes: math.min(spec.snakes, cars),
        blocks: spec.blocks,
        shells: spec.shells,
        tier: spec.tier,
      );
    }
  }

  (LevelDefinition, Solution)? _search(int level, LevelSpec spec, int variant) {
    LevelDefinition? best;
    Solution? bestSolution;
    var bestScore = 1 << 30;
    for (var attempt = 0; attempt < GameConfig.generatorAttempts; attempt++) {
      final rng = SeededRandom(GameConfig.seedFor(level) + attempt * 104729);
      final candidate = _attempt(level, spec, rng, variant);
      if (candidate == null) continue;
      final solution = solver.solve(_board(candidate));
      if (solution == null) continue;
      final score = _score(spec, solution);
      if (score < bestScore) {
        best = candidate;
        bestSolution = solution;
        bestScore = score;
        if (score == 0) break;
      }
    }
    return best == null ? null : (best, bestSolution!);
  }

  TrafficBoard _board(LevelDefinition level) => TrafficBoard(level);

  /// Düşük = hedefe yakın. Kolay bölümde aşama olmamalı; diğerlerinde hedef
  /// aşamaya ulaşmak, sonra uzun çözüm tercih edilir.
  int _score(LevelSpec spec, Solution s) {
    if (spec.targetPhases == 0) return s.phases * 100 + s.moves;
    final missing = spec.targetPhases - s.phases;
    return missing > 0 ? missing * 100 : 0;
  }

  LevelDefinition _finish(LevelDefinition level, Solution solution) {
    final n = level.number;
    final features = {...level.features};
    if (level.gates.any((g) => g.lock != null)) {
      features.add(LevelFeature.lockedGate);
    }
    if (level.cars.any((c) => c.isSnake)) {
      features.add(LevelFeature.snakes);
    }
    if (level.blocks.isNotEmpty) features.add(LevelFeature.blocks);
    if (level.cars.any((c) => c.shell != null)) {
      features.add(LevelFeature.twoColor);
    }
    if (level.cars.any((c) => c.frozenFor > 0)) {
      features.add(LevelFeature.frozenCars);
    }
    if (level.rows > 6 &&
        (n == GameConfig.boardGrowFromLevel ||
            n == GameConfig.bigBoardAll ||
            (level.rows >= 8 && n < GameConfig.bigBoardAll))) {
      features.add(LevelFeature.bigBoard);
    }
    if (n > 1 && (n - 1) % GameConfig.levelsPerWorld == 0) {
      features.add(LevelFeature.newLayout);
    }
    // Hamle sınırı kuralı kaldırıldı; bölümler yalnız süreyle sınırlı.
    final base = LevelDefinition(
      number: n,
      rows: level.rows,
      cols: level.cols,
      cars: level.cars,
      gates: level.gates,
      timeLimitSeconds: HandmadeLevels.byNumber.containsKey(n)
          ? level.timeLimitSeconds
          : GameConfig.timeLimitFor(
              drags: solution.drags,
              cells: solution.moves,
            ),
      features: features,
      solutionMoves: solution.moves,
      blocks: level.blocks,
      holes: level.holes,
    );
    return decorate(base, solution);
  }

  LevelDefinition decorate(LevelDefinition base, Solution solution) {
    for (final rule in _rules(base, solution)) {
      final data = base.toJson()..['rule'] = rule.toJson();
      final candidate = LevelDefinition.fromJson(data);
      final solved = solver.solve(TrafficBoard(candidate));
      if (solved != null &&
          (base.number > GameConfig.easyUntilLevel || solved.phases <= 2)) {
        data['solution'] = solved.moves;
        return LevelDefinition.fromJson(data);
      }
    }
    return base;
  }

  Iterable<PuzzleRule> _rules(LevelDefinition l, Solution solution) sync* {
    final n = l.number;
    if (n < 5) return;
    final board = TrafficBoard(l);
    final exits = solution.steps
        .whereType<ExitStep>()
        .where((s) => !s.peel)
        .toList();
    final gates = l.gates.where((g) => g.lock == null);
    final free = [
      for (var r = 0; r < l.rows; r++)
        for (var c = 0; c < l.cols; c++)
          if (board.carAt(r, c) == -1) (r, c),
    ];
    final path = <(int, int)>{
      for (final step in solution.steps)
        if (step is SnakeStep)
          step.cell
        else if (step is ExitStep)
          ...?board.snakeRoute(step.car)?.path,
    };
    final ordered = [
      ...path.where(free.contains),
      ...free.where((c) => !path.contains(c)),
    ];
    if (n % 5 == 0) {
      yield PuzzleRule(PuzzleKind.gold, cells: ordered.take(3).toList());
      return;
    }
    switch (n % 10) {
      case 6:
        for (final key in exits.take(3)) {
          for (final gate in gates) {
            if (gate.color != l.cars[key.car].color &&
                exits.any((e) => e.gate.id == gate.id)) {
              yield PuzzleRule(PuzzleKind.key, car: key.car, gate: gate.id);
            }
          }
        }
      case 7:
        for (final count in [if (n > 10) 2, 1]) {
          for (final cell in ordered) {
            yield PuzzleRule(PuzzleKind.barrier, cells: [cell], count: count);
          }
        }
      case 8:
      case 1:
        final garage = n % 10 == 1;
        final candidates = exits.reversed.where(
          (e) => l.cars[e.car].frozenFor == 0 && l.cars[e.car].shell == null,
        );
        final cars = candidates.toList()
          ..sort(
            (a, b) => l.cars[a.car].body!.length.compareTo(
              l.cars[b.car].body!.length,
            ),
          );
        if (garage && n >= 31) {
          // Yan yana iki kısa otobüsü ortak kepengin arkasına al.
          for (final a in cars) {
            final body = l.cars[a.car].body!;
            for (final b in cars) {
              if (a.car >= b.car) continue;
              final other = l.cars[b.car].body!;
              if (body.length + other.length > 8) continue;
              if (body.any(
                (x) => other.any(
                  (y) => (x.$1 - y.$1).abs() + (x.$2 - y.$2).abs() == 1,
                ),
              )) {
                yield PuzzleRule(
                  PuzzleKind.garage,
                  car: a.car,
                  secondCar: b.car,
                  count: n >= 101 ? 4 : 3,
                );
              }
            }
          }
        }
        for (final count in [if (garage) n > 50 ? 3 : 2, 1]) {
          for (final e in cars) {
            yield PuzzleRule(
              garage ? PuzzleKind.garage : PuzzleKind.mystery,
              car: e.car,
              count: count,
            );
          }
        }
      case 9:
        for (final g in gates) {
          if (exits.any((e) => e.gate.id == g.id)) {
            yield PuzzleRule(PuzzleKind.signal, gate: g.id);
          }
        }
    }
  }

  /// Öğretici bölümler düz (kare) tahtada.
  static const int firstShapedLevel = 1;

  /// Bölümün tahta şekli: kenarlardan girinti ve köşe kesikleri (delik
  /// hücreler). Bölüm numarasından türetilir; denemeler arasında sabit.
  /// Tahta bir hücre büyütülür, kesilen alan aşağı yukarı geri gelir.
  static Set<(int, int)> shapeFor(int number, int size, [int variant = 0]) {
    final rng = SeededRandom(number * 7919 + 13 + variant * 104723);
    final holes = <(int, int)>{};
    final target = 2 * size - 1;
    final sides = [...GateSide.values];
    rng.shuffle(sides);
    var tries = 0;
    while (holes.length < target && tries++ < 12) {
      final kind = rng.nextInt(3);
      if (kind == 0) {
        // Köşe kesiği: 1×2, 2×1 ya da 2×2.
        final cr = rng.nextInt(2) == 0 ? 0 : size - 1;
        final cc = rng.nextInt(2) == 0 ? 0 : size - 1;
        final h = 1 + rng.nextInt(2), w = 1 + rng.nextInt(2);
        if (h * w == 1) continue;
        for (var i = 0; i < h; i++) {
          for (var j = 0; j < w; j++) {
            holes.add((cr == 0 ? i : size - 1 - i, cc == 0 ? j : size - 1 - j));
          }
        }
      } else {
        // Kenar girintisi: 1–2 derin, kenarın bir parçası boyunca.
        final side = sides[tries % sides.length];
        final depth = rng.nextInt(3) == 0 ? 2 : 1;
        final len = 2 + rng.nextInt(math.max(1, size - 4));
        final a = rng.nextInt(math.max(1, size - len + 1));
        for (var i = a; i < a + len && i < size; i++) {
          for (var d = 0; d < depth; d++) {
            holes.add(switch (side) {
              GateSide.top => (d, i),
              GateSide.bottom => (size - 1 - d, i),
              GateSide.left => (i, d),
              GateSide.right => (i, size - 1 - d),
            });
          }
        }
      }
    }
    // Dar cep kalmasın: en çok bir komşusu olan hücre de delik olur.
    var changed = true;
    while (changed) {
      changed = false;
      for (var r = 0; r < size; r++) {
        for (var c = 0; c < size; c++) {
          if (holes.contains((r, c))) continue;
          var n = 0;
          for (final (dr, dc) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
            final rr = r + dr, cc = c + dc;
            if (rr >= 0 &&
                rr < size &&
                cc >= 0 &&
                cc < size &&
                !holes.contains((rr, cc))) {
              n++;
            }
          }
          if (n <= 1) {
            holes.add((r, c));
            changed = true;
          }
        }
      }
    }
    return holes;
  }

  /// [variant] < 0: düz tahta; aksi hâlde o numaralı şekil.
  LevelDefinition? _attempt(
    int number,
    LevelSpec spec,
    SeededRandom rng,
    int variant,
  ) {
    final shaped = variant >= 0;
    final size = shaped ? math.min(spec.size + 1, 9) : spec.size;
    final holes = shaped
        ? shapeFor(number, size, variant)
        : const <(int, int)>{};
    bool edgeOk(GateSide side, int index) => !holes.contains(switch (side) {
      GateSide.top => (0, index),
      GateSide.bottom => (size - 1, index),
      GateSide.left => (index, 0),
      GateSide.right => (index, size - 1),
    });
    final straight = spec.cars - spec.snakes;
    final colors = switch (spec.cars) {
      <= 2 => [CarColor.red, CarColor.blue],
      3 => [CarColor.red, CarColor.blue, CarColor.yellow],
      _ => [...CarColor.values],
    };
    final perColor = (spec.cars / (colors.length * 2.5)).ceil().clamp(1, 3);

    // Kapılar: kenar + satır / sütun çakışmaz.
    final gates = <Gate>[];
    final used = <String>{};
    for (final color in colors) {
      for (var k = 0; k < perColor; k++) {
        for (var tries = 0; tries < 20; tries++) {
          final side = rng.pick(GateSide.values);
          // Köşe hücrelerine kapı konmaz: çıkışlar kenarın orta kısmında.
          final index = 1 + rng.nextInt(size - 2);
          if (!edgeOk(side, index)) continue;
          if (!used.add('${side.name}$index')) continue;
          gates.add(
            Gate(id: gates.length, side: side, index: index, color: color),
          );
          break;
        }
      }
    }

    // Araç renkleri: her renkten en az bir; otobüs (sarı) ~%20.
    final carColors = straight > 0 ? <CarColor>[...colors] : <CarColor>[];
    final small = colors.where((c) => c != CarColor.yellow).toList();
    final busTarget = straight > 0 && colors.contains(CarColor.yellow)
        ? (straight * 0.2).round().clamp(1, straight)
        : 0;
    var buses = colors.contains(CarColor.yellow) ? 1 : 0;
    while (carColors.length < straight) {
      if (buses < busTarget) {
        carColors.add(CarColor.yellow);
        buses++;
      } else {
        carColors.add(small[carColors.length % small.length]);
      }
    }
    rng.shuffle(carColors);

    // Yerleştirme.
    final grid = List.generate(size, (_) => List.filled(size, false));
    for (final (r, c) in holes) {
      grid[r][c] = true;
    }

    // Gri engeller: kenar dışındaki boş hücrelere (kapı ağızlarını kapatmaz).
    final blocks = <(int, int)>[];
    final inner = [
      for (var r = 1; r < size - 1; r++)
        for (var c = 1; c < size - 1; c++)
          if (!holes.contains((r, c))) (r, c),
    ];
    rng.shuffle(inner);
    for (final cell in inner.take(spec.blocks)) {
      grid[cell.$1][cell.$2] = true;
      blocks.add(cell);
    }
    final cars = <CarSpec>[];
    for (final color in carColors) {
      final options = gates.where((g) => g.color == color).toList();
      rng.shuffle(options);
      CarSpec? placed;
      for (final gate in options) {
        placed = _place(cars.length, color, gate, grid, size, rng);
        if (placed != null) break;
      }
      if (placed == null) return null;
      cars.add(placed);
    }

    // Yılan otobüsler: tahtayı doldurur, zorluğa göre birkaç kare boş.
    final snakes = _packSnakes(
      spec.emptyCells,
      cars.length,
      spec.snakes,
      colors,
      grid,
      size,
      rng,
    );
    if (snakes == null) return null;
    cars.addAll(snakes);

    // İki renkli araçlar: çerçeve, kendi renginden farklı ve kapısı olan renk.
    final shellOf = <int, CarColor>{};
    final shellIds = [for (final c in cars) c.id];
    rng.shuffle(shellIds);
    for (final id in shellIds.take(spec.shells)) {
      final own = cars[id].color;
      final options = [
        for (final c in colors)
          if (c != own && gates.any((g) => g.color == c)) c,
      ];
      if (options.isEmpty) return null;
      shellOf[id] = rng.pick(options);
    }

    // Donmuş araçlar (düz otobüs donmaz — img_car_frozen_2; yılan donar).
    final frozenIds = [
      for (final c in cars)
        if (c.isSnake || c.color != CarColor.yellow) c.id,
    ];
    rng.shuffle(frozenIds);
    final frozen = <int, int>{
      for (final id in frozenIds.take(spec.frozen))
        id: 1 + rng.nextInt(spec.frozen + 1),
    };

    // Kilitler: başka renkteki araçlar çıkınca açılır.
    final lockGates = [...gates];
    rng.shuffle(lockGates);
    final locked = <int, GateLock>{};
    for (final gate in lockGates.take(spec.locks)) {
      final others = colors.where((c) => c != gate.color).toList();
      final color = rng.pick(others);
      final available = cars.where((c) => c.color == color).length;
      locked[gate.id] = GateLock(color: color, count: available.clamp(1, 2));
    }

    return LevelDefinition(
      number: number,
      rows: size,
      cols: size,
      cars: [
        for (final c in cars)
          if (c.isSnake)
            CarSpec.snake(
              id: c.id,
              color: c.color,
              body: c.body!,
              frozenFor: frozen[c.id] ?? 0,
              shell: shellOf[c.id],
            )
          else
            CarSpec(
              id: c.id,
              color: c.color,
              axis: c.axis,
              row: c.row,
              col: c.col,
              frozenFor: frozen[c.id] ?? 0,
            ),
      ],
      gates: [
        for (final g in gates)
          Gate(
            id: g.id,
            side: g.side,
            index: g.index,
            color: g.color,
            lock: locked[g.id],
          ),
      ],
      timeLimitSeconds: GameConfig.timeMinSeconds,
      blocks: blocks,
      holes: holes.toList(),
    );
  }

  /// [count] yılanı boş hücrelere sığdırır; sonunda tam
  /// [empty] hücre boş kalır. Az komşulu hücreden başlayıp
  /// az komşulu hücreye büyüyerek (tahta parçalanmasın) gövdeler kurulur,
  /// artan hücreler komşu yılan uçlarına eklenir. Olmazsa null.
  List<CarSpec>? _packSnakes(
    int empty,
    int firstId,
    int count,
    List<CarColor> colors,
    List<List<bool>> grid,
    int size,
    SeededRandom rng,
  ) {
    if (count == 0) return const [];
    const dirs = [(0, 1), (1, 0), (0, -1), (-1, 0)];
    bool inside((int, int) p) =>
        p.$1 >= 0 && p.$2 >= 0 && p.$1 < size && p.$2 < size;
    bool free((int, int) p) => inside(p) && !grid[p.$1][p.$2];
    int degree((int, int) p) => [
      for (final d in dirs) (p.$1 + d.$1, p.$2 + d.$2),
    ].where(free).length;
    List<(int, int)> freeCells() => [
      for (var r = 0; r < size; r++)
        for (var c = 0; c < size; c++)
          if (!grid[r][c]) (r, c),
    ];
    // En az komşulu adaylardan rastgele biri.
    (int, int)? pickLow(List<(int, int)> cells) {
      if (cells.isEmpty) return null;
      rng.shuffle(cells);
      var best = cells.first;
      for (final c in cells) {
        if (degree(c) < degree(best)) best = c;
      }
      return best;
    }

    final fill = freeCells().length - empty;
    if (fill < count * GameConfig.snakeMinLength) return null;
    final maxLen = math.max(
      GameConfig.snakeMaxLength,
      (fill / count).ceil() + 1,
    );
    final bodies = <List<(int, int)>>[];
    var left = fill;
    for (var k = 0; k < count; k++) {
      final rest = count - k;
      final avg = left / rest;
      final want = k == count - 1
          ? left
          : (avg + rng.nextInt(3) - 1).round().clamp(
              GameConfig.snakeMinLength,
              maxLen,
            );
      final start = pickLow(freeCells());
      if (start == null) return null;
      final body = [start];
      grid[start.$1][start.$2] = true;
      while (body.length < want) {
        final (r, c) = body.last;
        final next = pickLow([
          for (final d in dirs)
            if (free((r + d.$1, c + d.$2))) (r + d.$1, c + d.$2),
        ]);
        if (next == null) break;
        body.add(next);
        grid[next.$1][next.$2] = true;
      }
      if (body.length < GameConfig.snakeMinLength) return null;
      bodies.add(body);
      left -= body.length;
    }
    // Artan hücreleri komşu yılan uçlarına ekle.
    var changed = true;
    while (freeCells().length > empty && changed) {
      changed = false;
      for (final body in bodies) {
        if (freeCells().length <= empty) break;
        for (final atTail in const [true, false]) {
          final end = atTail ? body.last : body.first;
          final next = pickLow([
            for (final d in dirs)
              if (free((end.$1 + d.$1, end.$2 + d.$2)))
                (end.$1 + d.$1, end.$2 + d.$2),
          ]);
          if (next == null) continue;
          atTail ? body.add(next) : body.insert(0, next);
          grid[next.$1][next.$2] = true;
          changed = true;
          break;
        }
      }
    }
    if (freeCells().length != empty) return null;
    return [
      for (var k = 0; k < bodies.length; k++)
        CarSpec.snake(
          id: firstId + k,
          color: colors[k % colors.length],
          body: bodies[k],
        ),
    ];
  }

  CarSpec? _place(
    int id,
    CarColor color,
    Gate gate,
    List<List<bool>> grid,
    int size,
    SeededRandom rng,
  ) {
    final horizontal = gate.side.axis == CarAxis.horizontal;
    final length = color.carLength;
    final starts = <int>[];
    for (var s = 0; s + length <= size; s++) {
      var free = true;
      for (var i = 0; i < length && free; i++) {
        free = horizontal ? !grid[gate.index][s + i] : !grid[s + i][gate.index];
      }
      if (free) starts.add(s);
    }
    if (starts.isEmpty) return null;
    final start = rng.pick(starts);
    for (var i = 0; i < length; i++) {
      if (horizontal) {
        grid[gate.index][start + i] = true;
      } else {
        grid[start + i][gate.index] = true;
      }
    }
    return CarSpec(
      id: id,
      color: color,
      axis: horizontal ? CarAxis.horizontal : CarAxis.vertical,
      row: horizontal ? gate.index : start,
      col: horizontal ? start : gate.index,
    );
  }
}

/// Figma'daki örnek bölümlerin oynanabilir hâli (elle; çözücüyle doğrulanır).
/// Figma karelerindeki düzen görsel örnektir (bazı araçların hattında kapı
/// yok); bu tahtalar aynı tahta boyutu, renkler ve kapı yerleriyle kuruldu.
abstract final class HandmadeLevels {
  /// B01 — öğretici (3 yılan tren): önce kırmızı sağa çıkar, sonra mavi
  /// açılan yerden yukarı, en son sarı mavinin boşalttığı yoldan sağa.
  static final LevelDefinition b01 =
      LevelDefinition.parse(
        number: 1,
        // Figma 11 Öğretici (yeni yılan): 7×7, üç yılan; öğretici sırası
        // listedeki sırayla (en küçük kimlik önce): mavi yolu açar, kırmızı
        // yukarı çıkar, sarı dönemeçlerde kıvrılıp aşağı iner.
        board: const [
          '.......',
          '.......',
          '.......',
          '.......',
          '.......',
          '.......',
          '.......',
        ],
        gates: const ['B@right:2', 'R@top:1', 'Y@bottom:3'],
        features: const {LevelFeature.tutorial},
        snakes: const [
          (CarColor.blue, [(2, 3), (2, 2), (2, 1)]),
          (CarColor.red, [(3, 1), (4, 1), (5, 1)]),
          (CarColor.yellow, [(4, 3), (3, 3), (3, 4), (3, 5), (4, 5)]),
        ],
      ).copyWith(
        // Şekilli tahta: köşe kesikleri (kapılara ve araçlara değmez).
        holes: const [
          (0, 0),
          (0, 5),
          (0, 6),
          (1, 6),
          (5, 0),
          (6, 0),
          (6, 5),
          (6, 6),
          (5, 6),
        ],
      );

  /// Düz araçlı eski öğretici tahta (motor testleri için örnek).
  static final LevelDefinition straightDemo = LevelDefinition.parse(
    number: 1,
    board: const [
      '......',
      '......',
      '.RR...',
      '....b.',
      '....b.',
      'YYY...',
    ],
    gates: const ['R@right:2', 'B@bottom:4', 'Y@left:5'],
  );

  /// B07 — "Hamle sınırı: 12" (en kısa çözüm 10 hamle).
  static final LevelDefinition b07 = LevelDefinition.parse(
    number: 7,
    board: const [
      '......',
      '....b.',
      '.YYYb.',
      '..g...',
      '..g...',
      '..RR..',
    ],
    gates: const ['B@top:4', 'Y@right:2', 'G@bottom:2', 'R@left:5'],
    moveLimit: 12,
    // Kırmızı yılan: alttaki kırmızı çıkınca kuyruğundan kıvrılıp sola gider.
    snakes: const [
      (CarColor.red, [(3, 4), (3, 5), (4, 5), (5, 5)]),
    ],
  );

  /// B09 — kilitli kapı: yeşil ■ kapı 2 kırmızı ★ araç çıkınca açılır.
  static final LevelDefinition b09 = LevelDefinition.parse(
    number: 9,
    board: const [
      '.g....',
      '.gb...',
      'RRb.RR',
      '.g....',
      '.gYYY.',
      '......',
    ],
    gates: const ['B@top:2', 'R@left:2', 'Y@right:4', 'G@bottom:1!R2'],
    moveLimit: 27,
    snakes: const [
      (CarColor.blue, [(5, 3), (5, 4), (5, 5), (4, 5)]),
    ],
  );

  /// Bütün araçlar yılan olduğundan B07 / B09 artık üreticiden gelir;
  /// tahtaları örnek olarak duruyor. Öğretici (B01) düz araçlarla kalır.
  static final Map<int, LevelDefinition> byNumber = {1: b01};
}
