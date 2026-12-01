import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/game/board_geometry.dart';
import 'package:traffic_tangle/core/game/level_clock_controller.dart';
import 'package:traffic_tangle/domain/game/board.dart';
import 'package:traffic_tangle/domain/game/game_events.dart';
import 'package:traffic_tangle/domain/game/game_session.dart';
import 'package:traffic_tangle/domain/game/level_generator.dart';

void main() {
  test('start() olmadan debugAdvance ile durağan kare (golden)', () {
    final events = <GameEvent>[];
    final c = LevelClockController(
      vsync: const TestVSync(),
      onEvents: events.addAll,
    )..attach(GameSession(HandmadeLevels.b09));
    expect(c.isRunning, isFalse);
    expect(c.secondsLeft.value, 84);
    c.debugAdvance(0.5);
    expect(c.secondsLeft.value, 84); // yukarı yuvarlanır: 83.5 → "01:24"
    c.debugAdvance(80);
    expect(events.whereType<LowTime>(), hasLength(1));
    c.debugAdvance(10);
    expect(events.last, isA<TimeUp>());
    expect(c.secondsLeft.value, 0);
    expect(c.fraction.value, 0);
    c.dispose();
  });

  test("dondurma ValueNotifier ile HUD'a gider", () {
    final session = GameSession(HandmadeLevels.b01);
    final c = LevelClockController(vsync: const TestVSync())..attach(session);
    session.freezeTime();
    c.sync();
    expect(c.frozen.value, isTrue);
    c.debugAdvance(10.1);
    expect(c.frozen.value, isFalse);
    c.dispose();
  });

  testWidgets('Ticker: start / stop', (tester) async {
    final c = LevelClockController(vsync: tester)
      ..attach(GameSession(HandmadeLevels.b01))
      ..start();
    expect(c.isRunning, isTrue);
    await tester.pump();
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    c.stop();
    expect(c.isRunning, isFalse);
    expect(c.secondsLeft.value, 83);
    // takılma: tek karede 1 sn geçse de saat en çok 1/30 sn ilerler
    final before = c.session!.clock.remaining;
    c.start();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    c.stop();
    expect(
      before - c.session!.clock.remaining,
      lessThanOrEqualTo(LevelClockController.maxStep + 1e-9),
    );
    c.dispose();
  });

  test('BoardGeometry: sürükleme sınırı ve hücre', () {
    final g = BoardGeometry.fit(rows: 6, cols: 6, width: 300, gap: 4);
    expect(g.pitch, closeTo(300 / 6 + 4 * 1 / 6, 0.01));
    const back = SlideLimit(free: 1);
    const forward = SlideLimit(free: 2);
    expect(g.clampDrag(-500, back, forward), closeTo(-g.pitch, 0.01));
    expect(g.clampDrag(500, back, forward), closeTo(2 * g.pitch, 0.01));
    expect(g.cellsFor(g.pitch * 1.6), 2);
    expect(g.cellAt(const Offset(-1, 5)), isNull);
  });
}
