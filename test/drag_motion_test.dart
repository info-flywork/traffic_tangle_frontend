import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/game/drag_motion.dart';

void main() {
  test('Yeni adımda hız ve dünya konumu korunur', () {
    final m = DragMotion()..append(preview: 0.2, continuous: false);
    while (m.position < 0.72) {
      m.tick(1 / 120, 2);
    }
    final v = m.velocity;
    final p = m.position;
    m.append(preview: 0, continuous: true);
    expect(m.position + 1, closeTo(p, 1e-9));
    expect(m.velocity, v);
  });

  test('60 Hz ve 120 Hz aynı mesafeyi alır', () {
    double sample(int hz) {
      final m = DragMotion()..append(preview: 0, continuous: false);
      for (var i = 0; i < hz ~/ 15; i++) {
        m.tick(1 / hz, 3);
      }
      return m.position;
    }

    expect(sample(60), closeTo(sample(120), 0.001));
  });

  test('Uzak hedefe yetişir, son hücrede taşmadan durur', () {
    final m = DragMotion()..append(preview: 0, continuous: false);
    final slow = DragMotion()..append(preview: 0, continuous: false);
    for (var i = 0; i < 5; i++) {
      m.tick(1 / 60, 4);
      slow.tick(1 / 60, 0);
    }
    expect(m.position, greaterThan(slow.position));
    for (var i = 0; i < 20; i++) {
      m.tick(1 / 60, 0);
      expect(m.position, lessThanOrEqualTo(1));
    }
    expect(m.position, 1);
    expect(m.velocity, 0);
  });
}
