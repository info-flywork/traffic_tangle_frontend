@Tags(['flow'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/di/injection.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/data/model/progress/booster_type.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';

import 'support/flow_harness.dart';
import 'support/game_flow_support.dart';

/// Mağazadan alınan güçlendiriciler sonraki bölüme taşınır.
void main() {
  setUp(() => setUpGameFlow(prefs: progressPrefs()));

  testWidgets('satın alınan güçlendirici bölüm bitince kaybolmaz', (
    tester,
  ) async {
    final progress = getIt<ProgressRepository>();
    await pumpGameWith(tester, const GameArgs.play(2));
    await untilGameReady(tester);
    final before = progress.current.colorBoxCount;
    await tester.runAsync(
      () => progress.buyBooster(BoosterType.colorBox, 0, quantity: 3),
    );
    await tester.pump();
    expect(gameReady(tester).colorBoxCount, before + 3);
    await tester.runAsync(() => progress.completeLevel(2, movesUsed: 5));
    expect(progress.current.colorBoxCount, before + 3);
    await pumpGameWith(tester, const GameArgs.play(3));
    await untilGameReady(tester);
    expect(gameReady(tester).colorBoxCount, before + 3);
  });
}
