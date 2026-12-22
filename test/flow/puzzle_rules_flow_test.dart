@Tags(['flow'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/game/board_geometry.dart';
import 'package:traffic_tangle/domain/game/board.dart';
import 'package:traffic_tangle/domain/game/solver.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_event.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';

import 'support/game_flow_support.dart';

void main() {
  test('B51 sol ray uzak kenarda daralır, tahta merkezi sabit kalır', () {
    final matrix = BoardCamera.ground(356);
    Offset project(Offset p) => MatrixUtils.transformPoint(matrix, p);
    expect(project(Offset.zero), Offset.zero);
    final top = project(const Offset(-168, -168));
    final bottom = project(const Offset(-168, -24));
    expect(top.dx, closeTo(-162.69, .1));
    expect(top.dy, closeTo(-157.86, .1));
    expect(bottom.dx, closeTo(-167.22, .1));
    expect(bottom.dy, closeTo(-23.18, .1));
  });
  setUp(() => setUpGameFlow(prefs: progressPrefs(highestUnlockedLevel: 51)));
  testWidgets('Altı özel kural açılışta görünür', (t) async {
    await pumpGameWith(t, const GameArgs.play(5));
    await untilGameReady(t);
    for (final entry in {
      5: 'Altınların',
      6: 'anahtarlı',
      7: 'Bariyeri',
      8: 'gizli rengi',
      9: 'Yeşilde',
      11: 'Garajı',
      31: 'Garajı',
      41: 'Garajı',
      51: 'Garajı',
    }.entries) {
      if (entry.key != 5) {
        gameBloc(t).add(GameStarted(GameArgs.play(entry.key)));
        await t.pump();
        await untilGameReady(t);
      }
      expect(gameReady(t).level.number, entry.key);
      await t.pump(const Duration(milliseconds: 500));
      expect(find.textContaining(entry.value), findsOneWidget);
      if (entry.key >= 11) {
        expect(find.byKey(const ValueKey('garage-shutter')), findsOneWidget);
      }
      if (entry.key >= 11) {
        final moves = const Solver()
            .solve(TrafficBoard(gameReady(t).level))!
            .steps;
        for (final move in moves) {
          if (gameReady(t).session.countdown == 0) break;
          gameBloc(t).add(switch (move) {
            SnakeStep(:final cell, :final fromTail) => GameSnakeStepped(
              move.car,
              cell.$1,
              cell.$2,
              fromTail: fromTail,
            ),
            ExitStep() => GameCarDropped(move.car, 1),
            SlideStep(:final delta) => GameCarDropped(move.car, delta),
          });
          await t.pump();
          await t.pump(const Duration(milliseconds: 90));
        }
        expect(gameReady(t).session.countdown, 0);
        await t.pump(const Duration(milliseconds: 760));
        expect(find.byKey(const ValueKey('garage-shutter')), findsNothing);
        await t.pump(const Duration(seconds: 3));
      }
      expect(t.takeException(), isNull);
    }
  });
}
