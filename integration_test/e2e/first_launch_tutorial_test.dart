import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:traffic_tangle/generated/locale_keys.g.dart';
import 'package:traffic_tangle/presentation/section_select/view/section_select_view.dart';

import 'support/e2e_support.dart';

/// İlk açılış: sessiz cihaz girişi → öğretici (B01) → öğretici çözülür →
/// şehir. Öğretici bayrağı SUNUCUYA yazılmış olmalı (AR-29).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ilk açılış: öğretici oynanır → şehir, sunucuda tutorial_seen', (
    tester,
  ) async {
    await launchFreshApp(tester);
    await untilGameReady(tester);

    final start = gameReady(tester);
    expect(start.isTutorial, isTrue, reason: 'ilk açılış öğreticiyle başlar');
    expect(byText(LocaleKeys.game_skip_button), findsOneWidget);

    await solveLevel(tester);
    await pumpUntil(tester, find.byType(SectionSelectView));
    await pumpUntil(tester, find.byKey(const Key('city_play')));

    final server = await serverProgress(tester);
    expect(server.tutorialSeen, isTrue, reason: 'PATCH /me/progress gitmedi');
    expect(server.coins, 300, reason: 'öğretici coin vermez / harcamaz');
    expect(tester.takeException(), isNull);
  });
}
