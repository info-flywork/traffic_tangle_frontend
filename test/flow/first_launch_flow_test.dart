@Tags(['flow'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/view/game_view.dart';

import 'support/flow_harness.dart';
import 'support/game_flow_support.dart';

/// İlk açılış: splash → öğretici bölüm (tutorialSeen=false).
///
/// Şu an kırmızı: `SettingsRepository` DI'da kayıtlı değil (injection.dart),
/// splash açılışta çöker. Uygulama hatası — testi gevşetme.
void main() {
  setUp(() => setUpGameFlow(prefs: {}));

  testWidgets('ilk açılış splash sonrası öğretici bölüme gider', (
    tester,
  ) async {
    await pumpApp(tester);
    await untilFound(tester, find.byType(GameView));
    await untilGameReady(tester);

    final s = gameReady(tester);
    expect(s.isTutorial, isTrue);
    expect(s.phase, GamePhase.intro);
    expect(s.tutorialStep, 1);
    expect(s.tutorialHint, isNotNull, reason: 'ilk adımda el işareti olmalı');
    expect(tester.takeException(), isNull);
  });
}
