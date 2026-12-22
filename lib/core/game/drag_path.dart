import 'dart:ui' show Offset;

/// Aynı hücrenin son örneğini saklar, dönüşlerde ara hücreleri korur.
class DragPath {
  final _points = <((int, int), Offset)>[];
  int get length => _points.length;

  double ahead((int, int) end) {
    var previous = end;
    var distance = 0.0;
    for (final point in _points) {
      final cell = point.$1;
      distance += (cell.$1 - previous.$1).abs() + (cell.$2 - previous.$2).abs();
      if (distance >= 4) return 4;
      previous = cell;
    }
    return distance;
  }

  void clear() => _points.clear();

  void add((int, int) cell, Offset position) {
    if (_points.isNotEmpty && _points.last.$1 == cell) {
      _points.removeLast();
    }
    _points.add((cell, position));
  }

  Offset? target((int, int) end, {required bool held}) {
    while (_points.isNotEmpty && _points.first.$1 == end) {
      if (held && _points.length == 1) break;
      _points.removeAt(0);
    }
    return _points.isEmpty ? null : _points.first.$2;
  }
}
