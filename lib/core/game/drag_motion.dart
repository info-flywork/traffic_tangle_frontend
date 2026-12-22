import 'dart:math' as math;

/// Distance is measured in board cells, velocity in cells per second.
class DragMotion {
  double position = 1;
  double velocity = 0;

  // Rebase on the next validated cell without losing sub-cell progress.
  void append({required double preview, required bool continuous}) {
    position = continuous ? position - 1 : preview;
    if (!continuous) velocity = 0;
  }

  void tick(double elapsed, double ahead) {
    var dt = elapsed.clamp(0.0, 0.05);
    while (dt > 0 && position < 1) {
      final h = math.min(dt, 1 / 120);
      final distance = 1 - position + ahead;
      final cruise = 8.6 + 1.55 * (distance - 1).clamp(0.0, 3.0);
      final target = math.min(cruise, math.sqrt(2 * 145 * distance));
      velocity += (target - velocity).clamp(-165 * h, 210 * h);
      position = math.min(1.0, position + velocity * h);
      dt -= h;
    }
    if (position >= 1 && ahead == 0) velocity = 0;
  }
}
