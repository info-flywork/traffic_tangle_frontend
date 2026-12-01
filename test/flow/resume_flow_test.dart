@Tags(['flow'])
library;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';

import 'support/flow_harness.dart';
import 'support/game_flow_support.dart';

/// Yarım kalan bölüm: "Kaldığın yerden devam et?" → Devam et
/// (hamleler korunur).
void main() {
  setUp(() => setUpGameFlow(prefs: progressPrefs()));

  testWidgets('devam teklifi: Devam et kayıtlı hamleleri korur', (
    tester,
  ) async {
    final save = await midGameSave(tester);
    expect(save.movesUsed, greaterThan(0));
    await pumpGameWith(tester, GameArgs.resume(save));
    await untilGameReady(tester);

    final s = gameReady(tester);
    expect(s.phase, GamePhase.resumeOffer);
    expect(s.snapshot.movesUsed, save.movesUsed);
    expect(find.text('game.resume_title'.tr()), findsOneWidget);

    await tapKey(tester, 'game.resume_continue');
    final playing = gameReady(tester);
    expect(playing.phase, GamePhase.playing);
    expect(playing.snapshot.movesUsed, save.movesUsed);
    expect(tester.takeException(), isNull);
  });
}
