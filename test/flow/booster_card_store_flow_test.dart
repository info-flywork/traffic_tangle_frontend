@Tags(['flow'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/di/injection.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';
import 'package:traffic_tangle/presentation/store/view/store_view.dart';

import 'support/flow_harness.dart';
import 'support/game_flow_support.dart';

/// Oyundaki boş güçlendirici kartı → mağaza → satın al → stok kalıcı.
void main() {
  setUp(() => setUpGameFlow(prefs: progressPrefs()));

  testWidgets('kart üzerinden alınan güçlendirici kaydedilir', (tester) async {
    final progress = getIt<ProgressRepository>();
    await pumpGameWith(tester, const GameArgs.play(9));
    await untilGameReady(tester);
    expect(progress.current.colorBoxCount, 0);
    final coins = progress.current.coins;

    await tester.tap(find.byKey(const Key('game_tool_colorbox')));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(StoreView), findsOneWidget);

    final tile = find.descendant(
      of: find.byType(StoreView),
      matching: find.text('Renk Kutusu'),
    );
    await tester.scrollUntilVisible(
      tile,
      140,
      scrollable: find
          .descendant(
            of: find.byType(StoreView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(progress.current.colorBoxCount, 0);
    expect(progress.current.coins, coins);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Satın Al').last);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(progress.current.colorBoxCount, greaterThan(0));
    expect(progress.current.coins, lessThan(coins));
  });
}
