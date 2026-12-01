@Tags(['flow'])
library;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';

import 'support/flow_harness.dart';
import 'support/game_flow_support.dart';

/// Bölüm yüklenemezse hata gövdesi ve "Tekrar dene" (olmayan bölüm = 999).
void main() {
  setUp(() => setUpGameFlow(prefs: progressPrefs()));

  testWidgets(
    'bölüm yüklenemezse hata gösterilir, tekrar dene aynı bölümü ister',
    (
      tester,
    ) async {
      await pumpGameWith(tester, const GameArgs.play(999));
      await untilFound(tester, find.text('common.retry'.tr()));
      expect(gameBloc(tester).state, isA<GameError>());

      // Tekrar dene: açılış argümanı korunur → aynı (olmayan) bölüm yeniden
      // istenir, ilerlemedeki bölüme sapılmaz; yüklenemeyince hata sürer.
      await tapKey(tester, 'common.retry');
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await untilFound(tester, find.text('common.retry'.tr()));
      expect(gameBloc(tester).state, isA<GameError>());
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    },
  );
}
