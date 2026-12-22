import 'dart:math' as math;
import 'dart:ui';

import 'package:traffic_tangle/domain/game/board.dart';
import 'package:traffic_tangle/domain/game/game_snapshot.dart';
import 'package:traffic_tangle/domain/game/level.dart';

import 'package:vector_math/vector_math_64.dart' show Matrix4;

/// Sahne ve düzlemsel çizimler aynı kamera merkezini kullanır.
abstract final class BoardCamera {
  static const double tilt = 14 * math.pi / 180;
  static const double fov = 22 * math.pi / 180;
  static const padding = 64.0;
  static double distance(double height) =>
      (height + 2 * padding) / (2 * math.tan(fov / 2));

  /// Merkeze göre y ekseni kameraya yaklaşır, uzak kenar daralır.
  static Matrix4 ground(double height) => Matrix4.identity()
    ..setEntry(1, 1, math.cos(tilt))
    ..setEntry(3, 1, -math.sin(tilt) / distance(height));
}

/// Tahtanın ekrandaki ölçüleri ve sürüklemenin hücreye çevrilmesi.
/// Ekran (board widget'ı) çizimi ve dokunuşu bununla yapar; kurallar motorda.
class BoardGeometry {
  const BoardGeometry({
    required this.rows,
    required this.cols,
    required this.cellSize,
    this.gap = 0,
  });

  /// Kullanılabilir genişliğe sığan ızgara. Hücre ≥ [minCell] (dev not:
  /// dokunma alanı ≥ 44 px) — sığmazsa tahta kaydırılmaz, hücre küçülür.
  factory BoardGeometry.fit({
    required int rows,
    required int cols,
    required double width,
    double gap = 0,
  }) {
    final cell = (width - gap * (cols - 1)) / cols;
    return BoardGeometry(rows: rows, cols: cols, cellSize: cell, gap: gap);
  }

  static const double minCell = 44;

  final int rows;
  final int cols;
  final double cellSize;

  /// Hücreler arası boşluk.
  final double gap;

  double get pitch => cellSize + gap;

  Size get size => Size(
    cols * cellSize + (cols - 1) * gap,
    rows * cellSize + (rows - 1) * gap,
  );

  /// Hücrenin sol üst köşesi.
  Offset cellOrigin(int row, int col) => Offset(col * pitch, row * pitch);

  /// Aracın dikdörtgeni (hücre boşluklarını kapsar).
  Rect carRect(CarView car) {
    final o = cellOrigin(car.row, car.col);
    return Rect.fromLTWH(
      o.dx,
      o.dy,
      car.width * cellSize + (car.width - 1) * gap,
      car.height * cellSize + (car.height - 1) * gap,
    );
  }

  /// Dokunulan hücre; tahta dışıysa null.
  (int row, int col)? cellAt(Offset local) {
    final col = (local.dx / pitch).floor();
    final row = (local.dy / pitch).floor();
    if (row < 0 || col < 0 || row >= rows || col >= cols) return null;
    return (row, col);
  }

  /// Sürüklemenin eksen üzerindeki bileşeni (piksel).
  double axisDelta(CarAxis axis, Offset delta) =>
      axis == CarAxis.horizontal ? delta.dx : delta.dy;

  /// Sürüklemeyi motorun sınırına kırpar: boş hücreler kadar, hattın sonunda
  /// kapı varsa kapıya bir hücre daha (çıkış / "Yanlış kapı" denemesi).
  double clampDrag(double pixels, SlideLimit back, SlideLimit forward) {
    final minCells = back.free + (back.reachesGate ? 1 : 0);
    final maxCells = forward.free + (forward.reachesGate ? 1 : 0);
    return pixels.clamp(-minCells * pitch, maxCells * pitch);
  }

  /// Bırakılan sürüklemenin hücre sayısı (yarım hücreden yuvarlanır).
  /// Sonuç `SlideMove(car, cells)`; sınırın ötesi motorda çıkış denemesi.
  int cellsFor(double pixels) => (pixels / pitch).round();
}
