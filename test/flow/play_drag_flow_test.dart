@Tags(['flow'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';

import 'support/game_flow_support.dart';

/// Bölüm 1 (normal oyun): her araç kendi ekseninde sürüklenince 1 hücre
/// kayar, 1 hamle sayılır; diğer araçlar yerinde kalır.
void main() {
  setUp(() => setUpGameFlow(prefs: progressPrefs()));

  testWidgets('bölüm 1: yılan bir adım gider, hamle sayılır', (
    tester,
  ) async {
    await pumpGameWith(tester, const GameArgs.play(1));
    await untilGameReady(tester);

    final s = gameReady(tester);
    expect(s.phase, GamePhase.intro);
    expect(s.isTutorial, isFalse);
    final before = bodiesOf(s);
    final moves = s.snapshot.movesUsed;
    await snakeStepAny(tester);
    final after = gameReady(tester);
    expect(after.snapshot.movesUsed, moves + 1);
    final changed = [
      for (final e in before.entries)
        if (bodiesOf(after)[e.key].toString() != e.value.toString()) e.key,
    ];
    expect(changed, hasLength(1), reason: 'yalnız bir yılan hareket etmeli');
  });
}
