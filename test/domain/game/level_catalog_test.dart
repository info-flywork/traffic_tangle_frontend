import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/domain/game/board.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/game/game_session.dart';
import 'package:traffic_tangle/domain/game/level.dart';
import 'package:traffic_tangle/domain/game/level_generator.dart';
import 'package:traffic_tangle/domain/game/seeded_random.dart';
import 'package:traffic_tangle/domain/game/solver.dart';

List<LevelDefinition> _catalog() {
  final json =
      jsonDecode(File('assets/levels/levels.json').readAsStringSync())
          as Map<String, dynamic>;
  return [
    for (final l in json['levels'] as List<dynamic>)
      LevelDefinition.fromJson(l as Map<String, dynamic>),
  ];
}

/// Çözücünün adımlarını oturumda oynatır.
GameSession _playSolution(LevelDefinition level, Solution solution) {
  final s = GameSession(level);
  for (final step in solution.steps) {
    if (step case SnakeStep(:final car, :final cell, :final fromTail)) {
      expect(
        s.playSnakeStep(car, cell, fromTail: fromTail).rejected,
        isFalse,
        reason: 'B${level.number} yılan $car → $cell',
      );
      continue;
    }
    final move = switch (step) {
      SlideStep(:final car, :final delta) => SlideMove(car, delta),
      ExitStep(:final car, :final direction, :final distance) => SlideMove(
        car,
        direction * (distance + 1),
      ),
      SnakeStep() => throw StateError('yukarıda oynandı'),
    };
    expect(s.play(move).rejected, isFalse, reason: 'B${level.number} $move');
  }
  return s;
}

void main() {
  final levels = _catalog();

  test('Özel kurallar, kayıt ve yeniden başlatma', () {
    TrafficBoard board(int n) => TrafficBoard(levels[n - 1]);
    TrafficBoard resume(TrafficBoard b) =>
        TrafficBoard(b.level)..restore(b.toJson());
    final key = board(6);
    final gate = key.level.gates.firstWhere(
      (g) => g.id == key.level.rule!.gate,
    );
    expect(key.isGateOpen(gate), isFalse);
    key.remove(key.level.rule!.car!);
    expect(resume(key).isGateOpen(gate), isTrue);
    final barrier = board(7);
    final (r, c) = barrier.level.rule!.cells.single;
    expect(barrier.carAt(r, c), TrafficBoard.block);
    barrier.remove(0);
    expect(barrier.carAt(r, c), -1);
    expect(resume(barrier).carAt(r, c), -1);
    final lights = board(9);
    final signal = lights.level.gates.firstWhere(
      (g) => g.id == lights.level.rule!.gate,
    );
    expect(lights.isGateOpen(signal), isFalse);
    lights.remove(0);
    expect(resume(lights).isGateOpen(signal), isTrue);
    lights.remove(1);
    expect(lights.isGateOpen(signal), isFalse);
    for (final n in [8, 11, 31]) {
      final session = GameSession(levels[n - 1]);
      final rule = session.level.rule!;
      final ids = [rule.car!, if (rule.secondCar case final other?) other];
      for (final id in ids) {
        expect(session.canDrag(id), isFalse);
        expect(session.useMagicWand(id).rejected, isTrue);
      }
      for (var i = 0; i < rule.count; i++) {
        session.useMagicWand(
          session.snapshot.cars.firstWhere((c) => !ids.contains(c.id)).id,
        );
      }
      final saved = GameSession.fromJson(session.level, session.toJson());
      for (final id in ids) {
        expect(saved.canDrag(id), isTrue);
      }
    }
  });
  test('B5 çözümündeki gerçek geçişler altın toplar', () {
    final level = levels[4];
    final solved = const Solver().solve(TrafficBoard(level))!;
    final session = _playSolution(level, solved);
    expect(session.collectedGold, isNotEmpty);
    expect(level.rule!.cells, containsAll(session.collectedGold));
  });
  test('Aynı altın iki kez toplanmaz ve kayıtla korunur', () {
    final b = TrafficBoard(levels[4]);
    final target = b.level.rule!.cells.first;
    b.collect(target);
    b.collect(target);
    expect(b.collected, {target});
    final restored = TrafficBoard(b.level)..restore(b.toJson());
    expect(restored.collected, {target});
    expect(TrafficBoard(b.level).collected, isEmpty);
  });
  test('SeededRandom: aynı tohum aynı dizi (mulberry32)', () {
    final a = SeededRandom(1);
    expect(a.nextUint32(), 2693262067);
    final b = SeededRandom(42);
    final c = SeededRandom(42);
    expect(
      List.generate(10, (_) => b.nextInt(100)),
      List.generate(10, (_) => c.nextInt(100)),
    );
  });

  test('katalog 200 bölüm, sırayla numaralı', () {
    expect(levels, hasLength(GameConfig.levelCount));
    for (var i = 0; i < levels.length; i++) {
      expect(levels[i].number, i + 1);
    }
  });

  test('her bölüm çözülebilir ve çözüm oturumda bölümü bitirir', () {
    const solver = Solver();
    for (final level in levels) {
      final solution = solver.solve(TrafficBoard(level));
      expect(solution, isNotNull, reason: 'B${level.number} çözümsüz');
      final s = _playSolution(level, solution!);
      expect(s.carsLeft, 0, reason: 'B${level.number}');
      final limit = level.moveLimit;
      if (limit != null) {
        expect(solution.moves, lessThanOrEqualTo(limit));
      }
    }
  });

  test('her araç kendi renginde bir kapının hattında', () {
    for (final level in levels) {
      for (final car in level.cars) {
        if (car.isSnake) {
          // Yılan kıvrılarak gider: tahtada kendi renginde kapı yeterli.
          expect(
            level.gates.any((g) => g.color == car.color),
            isTrue,
            reason: 'B${level.number} yılan ${car.id}',
          );
          continue;
        }
        final line = car.axis == CarAxis.horizontal ? car.row : car.col;
        expect(
          level.gates.any(
            (g) =>
                g.color == car.color &&
                g.side.axis == car.axis &&
                g.index == line,
          ),
          isTrue,
          reason: 'B${level.number} araç ${car.id}',
        );
      }
    }
  });

  test('bütün araçlar kıvrık yılan otobüs', () {
    for (final level in levels) {
      final snakes = level.cars.where((c) => c.isSnake).toList();
      expect(snakes, hasLength(level.cars.length), reason: 'B${level.number}');
      for (final s in snakes) {
        expect(s.body!.length, greaterThanOrEqualTo(3));
      }
    }
  });

  test('üretici belirlenimci: katalog yeniden üretilen bölümlerle aynı', () {
    const generator = LevelGenerator();
    for (final n in [2, 12, 33, 50, 120, 200]) {
      expect(generator.generate(n), levels[n - 1], reason: 'B$n');
    }
  });

  test('Figma örnek bölümleri', () {
    expect(levels[0].cars, HandmadeLevels.b01.cars);
    expect(levels[0].features, contains(LevelFeature.tutorial));
    expect(levels[6].moveLimit, isNull); // hamle sınırı kaldırıldı
    // Her 10. bölüm zor: kalabalık tahta ve gri engel.
    final b50 = levels[49];
    expect(b50.rows, greaterThanOrEqualTo(6));
    expect(b50.blocks, isNotEmpty);
  });

  test('zorluk eğrisi: ilk bölümler kolay, tahta ve araç sayısı büyür', () {
    const solver = Solver();
    for (final level in levels.take(GameConfig.easyUntilLevel)) {
      expect(solver.solve(TrafficBoard(level))!.phases, lessThanOrEqualTo(2));
    }
    // Kolay görünümlü küçük tahta yok: üretilen bölümler en az 6×6.
    expect(levels.skip(1).every((l) => l.rows >= 6), isTrue);
    expect(levels.map((l) => l.rows).toSet(), containsAll([7, 8, 9]));
    // Şekilli tahta: kare tabana en çok iki kenar sırası eklenir.
    for (final l in levels) {
      expect((l.rows - l.cols).abs(), lessThanOrEqualTo(2));
      expect(l.rows, inInclusiveRange(4, 10));
    }
    expect(levels.where((l) => l.holes.isEmpty), isEmpty);
    // Yılanlar tahtayı doldurur: zorluğa göre 3–5 kare boş (kenar
    // çıkıntılarındaki boş hücreler hariç en az bu kadar).
    for (final l in levels.skip(1)) {
      final used =
          l.cars.fold(0, (n, c) => n + c.body!.length) + l.blocks.length;
      expect(
        l.rows * l.cols - used,
        greaterThanOrEqualTo(LevelSpec.emptyFor(LevelSpec.tierFor(l.number))),
        reason: 'B${l.number}',
      );
    }
    expect(
      levels.take(39).any((l) => l.cars.any((c) => c.frozenFor > 0)),
      isFalse,
    );
    // Zor bölümlerin payı ikinci yarıda daha fazla.
    int big(Iterable<LevelDefinition> ls) =>
        ls.where((l) => l.rows >= 9).length;
    expect(big(levels.skip(100)), greaterThan(big(levels.take(100))));
    expect(
      levels.every(
        (l) =>
            l.timeLimitSeconds >= GameConfig.timeMinSeconds &&
            l.timeLimitSeconds <= GameConfig.timeMaxSeconds,
      ),
      isTrue,
    );
  });
}
