@Tags(['flow'])
library;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/di/injection.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';

import 'support/flow_harness.dart';
import 'support/game_flow_support.dart';

/// Devam teklifi → Baştan başla: yarım kayıt silinir, bölüm sıfır hamleyle
/// açılır.
void main() {
  setUp(() => setUpGameFlow(prefs: progressPrefs()));

  testWidgets('devam teklifi: Baştan başla kaydı siler ve sıfırdan açar', (
    tester,
  ) async {
    final save = await midGameSave(tester);
    await getIt<ProgressRepository>().saveGame(save);
    expect(getIt<ProgressRepository>().hasSavedGame, isTrue);

    await pumpGameWith(tester, GameArgs.resume(save));
    await untilGameReady(tester);
    expect(gameReady(tester).phase, GamePhase.resumeOffer);

    await tapKey(tester, 'game.resume_restart');
    final s = gameReady(tester);
    expect(s.phase, GamePhase.intro);
    expect(s.snapshot.movesUsed, 0);
    expect(s.snapshot.carsExited, 0);
    expect(getIt<ProgressRepository>().hasSavedGame, isFalse);
    expect(find.text('game.resume_title'.tr()), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
