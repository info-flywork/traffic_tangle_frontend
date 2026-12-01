@Tags(['flow'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';
import 'package:traffic_tangle/presentation/game/view/game_view.dart';

import 'support/game_flow_support.dart';

/// Öğretici (B01): yalnızca sıradaki araç sürüklenir; her araç kendi
/// kapısına doğru çıkarılınca bir sonraki adıma geçilir.
void main() {
  setUp(() => setUpGameFlow(prefs: progressPrefs(tutorialSeen: false)));

  testWidgets('öğretici: kilitli araç hareket etmez, sıradaki araçlar çıkar', (
    tester,
  ) async {
    await pumpGameWith(tester, const GameArgs.tutorial());
    await untilGameReady(tester);

    final start = gameReady(tester);
    expect(start.isTutorial, isTrue);
    expect(start.phase, GamePhase.intro);
    expect(start.tutorialStep, 1);

    final draggable = start.snapshot.cars
        .where((c) => start.session.canDrag(c.id))
        .map((c) => c.id)
        .toList();
    expect(draggable, hasLength(1), reason: 'öğreticide tek araç sürüklenmeli');

    // Sıradaki olmayan araç: motor reddeder, konum ve hamle değişmez.
    final locked = start.snapshot.cars.firstWhere(
      (c) => c.id != draggable.single,
    );
    final before = bodiesOf(start);
    final lockedSteps = [
      for (final t in const [false, true])
        for (final c in start.session.snakeStepsOf(locked.id, fromTail: t))
          (c, t),
    ];
    if (lockedSteps.isNotEmpty) {
      final (cell, t) = lockedSteps.first;
      await snakeStep(tester, locked.id, cell, fromTail: t);
    }
    final afterLocked = gameReady(tester);
    expect(
      bodiesOf(afterLocked).toString(),
      before.toString(),
      reason: 'kilitli araç hareket etti',
    );
    expect(afterLocked.snapshot.movesUsed, 0);

    // Sıradaki yılanı her adımda kapısına götür.
    for (var guard = 0; guard < 6; guard++) {
      if (find.byType(GameView).evaluate().isEmpty) break; // bölüm bitti
      final s = gameReady(tester);
      final ids = s.snapshot.cars
          .where((c) => s.session.canDrag(c.id))
          .map((c) => c.id)
          .toList();
      if (ids.isEmpty) break;
      final exitedBefore = s.snapshot.carsExited;
      await driveSnakeOut(tester, ids.single);
      if (find.byType(GameView).evaluate().isEmpty) break;
      expect(gameReady(tester).snapshot.carsExited, exitedBefore + 1);
    }
    // Bölüm sonu ekranının zamanlayıcıları bitsin.
    await tester.pump(const Duration(seconds: 10));
    expect(tester.takeException(), isNull);
  });
}
