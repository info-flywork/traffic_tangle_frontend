@Tags(['flow'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';

import 'support/game_flow_support.dart';

/// Öğretici el işareti: ilk adımda gösterilen ipucu, sürüklenebilen aracı
/// göstermeli. Şu an `findHint()` kısıtsız çözücüden gelir (game_session.dart):
/// ipucu öğretici aracını göstermeyebilir — uygulama hatası, issue'da.
void main() {
  setUp(() => setUpGameFlow(prefs: progressPrefs(tutorialSeen: false)));

  testWidgets('öğretici ilk adımda el işaretini sürüklenebilir araca verir', (
    tester,
  ) async {
    await pumpGameWith(tester, const GameArgs.tutorial());
    await untilGameReady(tester);

    final s = gameReady(tester);
    final draggable = s.snapshot.cars
        .where((c) => s.session.canDrag(c.id))
        .map((c) => c.id)
        .toList();
    expect(draggable, hasLength(1));
    expect(
      s.tutorialHint,
      isNotNull,
      reason: 'öğreticinin ilk adımında el işareti yok',
    );
    expect(
      s.tutorialHint!.car,
      draggable.single,
      reason: 'el işareti sürüklenemeyen bir aracı gösteriyor',
    );
  });
}
