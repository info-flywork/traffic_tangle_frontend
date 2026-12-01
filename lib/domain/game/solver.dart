import 'dart:collection';

import 'package:traffic_tangle/domain/game/board.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/game/level.dart';
import 'package:traffic_tangle/domain/game/snake_route.dart';

/// Çözümün bir adımı.
sealed class SolverStep {
  const SolverStep(this.car);

  final int car;

  /// Adımın hamle bedeli (hücre; çıkış 1 hücre daha).
  int get cost;
}

/// Aracı kendi ekseninde [delta] hücre kaydır.
final class SlideStep extends SolverStep {
  const SlideStep(super.car, this.delta);

  final int delta;

  @override
  int get cost => delta.abs();
}

/// Yılanın bir ucunu ([fromTail]) komşu [cell]'e bir adım götür.
final class SnakeStep extends SolverStep {
  const SnakeStep(super.car, this.cell, {required this.fromTail});

  final Cell cell;
  final bool fromTail;

  @override
  int get cost => 1;
}

/// Aracı [direction] yönünde kaydırıp [gate]'ten çıkar.
final class ExitStep extends SolverStep {
  const ExitStep(
    super.car,
    this.direction,
    this.distance,
    this.gate, {
    this.route,
    this.peel = false,
  });

  /// Yılanın kapıya yolu (çerçeve bırakırken tahtada yürütülür).
  final SnakeRoute? route;

  /// Araç çıkmaz, yalnız dış çerçevesini bu kapıda bırakır.
  final bool peel;

  final int direction;

  /// Kapıya kadar boş hücre.
  final int distance;
  final Gate gate;

  @override
  int get cost => distance + 1;
}

/// Çözücünün bulduğu çözüm.
class Solution {
  const Solution(this.steps, this.phases);

  final List<SolverStep> steps;

  /// Yer açmak için arama gereken aşama sayısı (zorluk ölçüsü).
  final int phases;

  /// Oyuncunun parmak hareketi sayısı: aynı aracın art arda adımları tek
  /// sürükleme sayılır.
  int get drags {
    var n = 0;
    int? last;
    for (final s in steps) {
      if (s.car != last) n++;
      last = s.car;
    }
    return n;
  }

  /// Toplam hamle (hücre + çıkış).
  int get moves => steps.fold(0, (sum, s) => sum + s.cost);
}

/// Bulmaca çözücü. Çıkmak her zaman iyidir (yer açar, kilit ve buz
/// sayaçlarını ilerletir; kaymalar geri alınabilir), bu yüzden çıkabilen
/// araç hemen çıkarılır; hiçbiri çıkamıyorsa en az kaymayla bir aracın
/// çıkabileceği düzen genişlik öncelikli aranır. Arama aşama başına
/// [nodeLimit] durumla sınırlı: sınır aşılırsa "çözüm yok" sayılır.
class Solver {
  const Solver({this.nodeLimit = GameConfig.solverNodeLimit});

  final int nodeLimit;

  /// Çözüm ya da null (çözümsüz / arama sınırı aşıldı).
  Solution? solve(TrafficBoard start) {
    final board = start.copy();
    final steps = <SolverStep>[];
    var phases = 0;
    while (!board.isCleared) {
      if (_exitAll(board, steps)) continue;
      final path = _search(board);
      if (path == null) return null;
      phases++;
      for (final step in path) {
        _apply(board, step);
        steps.add(step);
      }
    }
    return Solution(steps, phases);
  }

  /// İpucu: çözümün ilk adımı; çözüm yoksa null.
  SolverStep? firstStep(TrafficBoard board) {
    final ready = _firstExit(board);
    if (ready != null) return ready;
    final solution = solve(board);
    if (solution == null || solution.steps.isEmpty) return null;
    return solution.steps.first;
  }

  /// Şu an çıkabilen araçlardan kapıya en yakını (eşitlikte küçük kimlik).
  ExitStep? _firstExit(TrafficBoard board) {
    ExitStep? best;
    for (var car = 0; car < board.carCount; car++) {
      final snake = board.snakeRoute(car);
      final route = snake != null
          ? (snake.gate.side.direction, snake.path.length, snake.gate)
          : board.exitRoute(car);
      if (route == null) continue;
      final (direction, distance, gate) = route;
      if (best == null || distance < best.distance) {
        best = ExitStep(
          car,
          direction,
          distance,
          gate,
          route: snake,
          peel: board.hasShell(car),
        );
      }
    }
    return best;
  }

  /// Çıkabilen bütün araçları çıkarır; en az biri çıktıysa true.
  bool _exitAll(TrafficBoard board, List<SolverStep> steps) {
    var any = false;
    for (var step = _firstExit(board); step != null; step = _firstExit(board)) {
      _apply(board, step);
      steps.add(step);
      any = true;
    }
    return any;
  }

  /// En az kaymayla bir aracın çıkabildiği düzene giden yol.
  static void _apply(TrafficBoard board, SolverStep step) {
    switch (step) {
      case SlideStep(:final car, :final delta):
        board.move(car, delta);
      case SnakeStep(:final car, :final cell, :final fromTail):
        board.moveSnake(car, cell, fromTail: fromTail);
      case ExitStep(:final car, :final route, peel: true):
        board
          ..walkRoute(car, route!)
          ..peel(car);
      case ExitStep():
        board.remove(step.car);
    }
  }

  List<SolverStep>? _search(TrafficBoard start) {
    final movable = [
      for (var i = 0; i < start.carCount; i++)
        if (!start.exited[i] && !start.isFrozen(i)) i,
    ];
    if (movable.isEmpty) return null;
    final parents = <String, (String, SolverStep)?>{start.positionKey: null};
    final queue = Queue<TrafficBoard>()..add(start.copy());
    while (queue.isNotEmpty) {
      final board = queue.removeFirst();
      final key = board.positionKey;
      for (final car in movable) {
        if (board.bodies[car] != null) {
          for (final fromTail in const [false, true]) {
            for (final cell in board.snakeSteps(car, fromTail: fromTail)) {
              final step = SnakeStep(car, cell, fromTail: fromTail);
              final next = board.copy();
              _apply(next, step);
              final nextKey = next.positionKey;
              if (parents.containsKey(nextKey)) continue;
              parents[nextKey] = (key, step);
              if (_hasExit(next, movable)) return _path(parents, nextKey);
              if (parents.length > nodeLimit) return null;
              queue.add(next);
            }
          }
          continue;
        }
        for (final direction in const [-1, 1]) {
          final free = board.freeCells(car, direction);
          for (var k = 1; k <= free; k++) {
            final next = board.copy()..move(car, k * direction);
            final nextKey = next.positionKey;
            if (parents.containsKey(nextKey)) continue;
            parents[nextKey] = (key, SlideStep(car, k * direction));
            if (_hasExit(next, movable)) return _path(parents, nextKey);
            if (parents.length > nodeLimit) return null;
            queue.add(next);
          }
        }
      }
    }
    return null;
  }

  bool _hasExit(TrafficBoard board, List<int> movable) {
    for (final car in movable) {
      if (board.exitRoute(car) != null) return true;
      if (board.snakeRoute(car) != null) return true;
    }
    return false;
  }

  List<SolverStep> _path(
    Map<String, (String, SolverStep)?> parents,
    String end,
  ) {
    final path = <SolverStep>[];
    var key = end;
    while (true) {
      final entry = parents[key];
      if (entry == null) break;
      path.add(entry.$2);
      key = entry.$1;
    }
    return path.reversed.toList();
  }
}
