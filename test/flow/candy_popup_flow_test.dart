@Tags(['flow'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/widgets/app_popup.dart';
import 'package:traffic_tangle/data/model/progress/level_result.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/game/game_events.dart' show TimeUp;
import 'package:traffic_tangle/presentation/game/bloc/game_event.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';
import 'package:traffic_tangle/presentation/level_complete/view/level_complete_view.dart';
import 'support/game_flow_support.dart';

void main() {
  setUp(() => setUpGameFlow(prefs: progressPrefs()));
  for (final reduced in [false, true]) {
    testWidgets('Bonuslu bakiye doğru biter, azaltılmış hareket: $reduced', (
      t,
    ) async {
      final sounds = <bool>[];
      await t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: Scaffold(
              body: LevelCompleteResultCard(
                result: const LevelResult(
                  levelNumber: 20,
                  movesUsed: 7,
                  coinBalance: 805,
                  worldBonus: 500,
                ),
                previousBalance: 300,
                actionsEnabled: true,
                onCoin: sounds.add,
              ),
            ),
          ),
        ),
      );
      if (reduced) expect(find.text('805'), findsOneWidget);
      await t.pumpAndSettle(const Duration(milliseconds: 32));
      expect(find.text('805'), findsOneWidget);
      expect(find.text('+505'), findsOneWidget);
      expect(sounds.length, reduced ? 0 : 16);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('Beş altın tek tek bakiyeye ulaşır', (t) async {
    final sounds = <bool>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LevelCompleteResultCard(
            result: const LevelResult(
              levelNumber: 1,
              movesUsed: 4,
              coinBalance: 305,
            ),
            previousBalance: 300,
            actionsEnabled: true,
            onCoin: sounds.add,
          ),
        ),
      ),
    );
    double scale(int i) => t
        .widget<Transform>(find.byKey(ValueKey('win-star-$i')))
        .transform
        .entry(0, 0);
    expect(scale(0), 0);
    expect(find.text('300'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 300));
    expect(scale(0), greaterThan(scale(1)));
    expect(scale(1), greaterThan(0));
    expect(scale(2), 0);
    await t.pump();
    for (var i = 1; i <= 5; i++) {
      await t.pump(Duration(milliseconds: i == 1 ? 550 : 132));
      expect(find.text('${300 + i}'), findsOneWidget);
    }
    await t.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      expect(scale(i), 1);
    }
    expect(sounds, [false, false, false, false, true]);
    expect(t.takeException(), isNull);
  });
  testWidgets('Süre bitti ekranı ek süre fiyatını gösterir', (t) async {
    await pumpGameWith(t, const GameArgs.play(1));
    await untilGameReady(t);
    await snakeStepAny(t);
    gameBloc(t).add(const GameClockEvents([TimeUp(1)]));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(
      t.widget<CandyCard>(find.byType(CandyCard)).theme,
      CandyTheme.timeout,
    );
    expect(find.text('${GameConfig.extraTimePrice}'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Kısa ekranda sonuç kartı ve altın ödülü', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 420));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LevelCompleteResultCard(
            result: LevelResult(
              levelNumber: 4,
              movesUsed: 9,
              coinBalance: 315,
              coinsEarned: 15,
            ),
            previousBalance: 300,
            actionsEnabled: true,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('+15'), findsOneWidget);
    expect(t.widget<CandyCard>(find.byType(CandyCard)).theme, CandyTheme.win);
    await t.ensureVisible(find.byType(CandyButton));
    expect(t.takeException(), isNull);
  });
}
