@Tags(['golden'])
library;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:traffic_tangle/domain/game/game_notice.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_bloc.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_event.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/view/game_view.dart';

import 'support/game_fixtures.dart';
import 'support/golden_harness.dart';

class _MockGameBloc extends MockBloc<GameEvent, GameState>
    implements GameBloc {}

void main() {
  setUpAll(setUpGoldenEnvironment);

  testWidgets('low_moves golden', (tester) async {
    final bloc = _MockGameBloc();
    final state = gameFixture(
      figmaBoard(moveLimit: 12),
      notice: const GameNotice(GameNoticeKind.lowMoves),
    );
    whenListen(bloc, Stream<GameState>.value(state), initialState: state);
    await pumpGolden(
      tester,
      BlocProvider<GameBloc>.value(value: bloc, child: const GameView()),
      size: const Size(430, 1044),
    );
    await expectGolden(find.byType(MaterialApp), 'goldens/low_moves.png');
    expectFitsOnePage(tester);
    expectNoInvisibleBoxes(tester);
  });
}
