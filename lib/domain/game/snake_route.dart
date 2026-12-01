import 'dart:collection';

import 'package:traffic_tangle/domain/game/level.dart';

/// Hücre (satır, sütun).
typedef Cell = (int, int);

/// Yılan otobüsün kapıya giden yolu: hangi uçtan çıktığı ([fromTail]),
/// ucun sırayla gireceği hücreler ([path]; uç zaten kenardaysa boş) ve kapı.
class SnakeRoute {
  const SnakeRoute({
    required this.fromTail,
    required this.path,
    required this.gate,
  });

  final bool fromTail;
  final List<Cell> path;
  final Gate gate;

  /// Gövde, çıkış yönünde baştan kuyruğa (uç önde).
  List<Cell> leading(List<Cell> body) =>
      fromTail ? body.reversed.toList() : body;
}

/// Yılan otobüs kuralları (saf; tahta da görünüm de aynısını kullanır).
///
/// Yılan kaymaz; dokununca iki ucundan biri boş hücreler boyunca kıvrılarak
/// kendi rengindeki açık bir kapıya gider, gövde aynı yolu izler ve çıkar.
/// Yol yalnız boş hücrelerden geçer (kendi gövdesinden geçmez).
abstract final class SnakeRules {
  /// En kısa yol (eşitlikte baş ucu); yoksa null.
  static SnakeRoute? route({
    required int rows,
    required int cols,
    required List<Cell> body,
    required CarColor color,
    required Iterable<Gate> openGates,
    required bool Function(int row, int col) isFree,
  }) {
    final gates = [
      for (final g in openGates)
        if (g.color == color) g,
    ];
    if (gates.isEmpty || body.isEmpty) return null;
    SnakeRoute? best;
    for (final fromTail in const [false, true]) {
      final start = fromTail ? body.last : body.first;
      final found = _bfs(rows, cols, start, gates, isFree);
      if (found == null) continue;
      if (best == null || found.$1.length < best.path.length) {
        best = SnakeRoute(fromTail: fromTail, path: found.$1, gate: found.$2);
      }
    }
    return best;
  }

  /// Kapının içindeki kenar hücresi.
  static Cell gateCell(Gate g, int rows, int cols) => switch (g.side) {
    GateSide.left => (g.index, 0),
    GateSide.right => (g.index, cols - 1),
    GateSide.top => (0, g.index),
    GateSide.bottom => (rows - 1, g.index),
  };

  /// Kapının dışa bakan birim adımı (satır, sütun).
  static Cell outward(GateSide side) => switch (side) {
    GateSide.left => (0, -1),
    GateSide.right => (0, 1),
    GateSide.top => (-1, 0),
    GateSide.bottom => (1, 0),
  };

  /// Ucun dışa baktığı yön (uç → komşusunun tersi). Tek hücrede (0, 0).
  static Cell facing(List<Cell> body, {required bool fromTail}) {
    if (body.length < 2) return (0, 0);
    final a = fromTail ? body.last : body.first;
    final b = fromTail ? body[body.length - 2] : body[1];
    return (a.$1 - b.$1, a.$2 - b.$2);
  }

  static (List<Cell>, Gate)? _bfs(
    int rows,
    int cols,
    Cell start,
    List<Gate> gates,
    bool Function(int row, int col) isFree,
  ) {
    Gate? targetAt(Cell c) {
      for (final g in gates) {
        if (gateCell(g, rows, cols) == c) return g;
      }
      return null;
    }

    final startGate = targetAt(start);
    if (startGate != null) return (const <Cell>[], startGate);
    final parent = <Cell, Cell>{start: start};
    final queue = Queue<Cell>()..add(start);
    while (queue.isNotEmpty) {
      final cur = queue.removeFirst();
      for (final (dr, dc) in const [(0, 1), (1, 0), (0, -1), (-1, 0)]) {
        final next = (cur.$1 + dr, cur.$2 + dc);
        final (r, c) = next;
        if (r < 0 || c < 0 || r >= rows || c >= cols) continue;
        if (parent.containsKey(next) || !isFree(r, c)) continue;
        parent[next] = cur;
        final gate = targetAt(next);
        if (gate != null) {
          final path = <Cell>[];
          for (var p = next; p != start; p = parent[p]!) {
            path.add(p);
          }
          return (path.reversed.toList(), gate);
        }
        queue.add(next);
      }
    }
    return null;
  }
}
