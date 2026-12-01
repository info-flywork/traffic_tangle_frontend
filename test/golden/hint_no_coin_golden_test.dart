@Tags(['golden'])
library;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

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

  testWidgets('hint_no_coin golden', (tester) async {
    final bloc = _MockGameBloc();
    final state = gameFixture(
      figmaBoard(),
      phase: GamePhase.hintNoCoin,
      coins: 40,
    );
    whenListen(bloc, Stream<GameState>.value(state), initialState: state);
    await pumpGolden(
      tester,
      BlocProvider<GameBloc>.value(value: bloc, child: const GameView()),
    );
    await expectGolden(find.byType(MaterialApp), 'goldens/hint_no_coin.png');
    expectFitsOnePage(tester);
    expectNoInvisibleBoxes(tester);
  });
}
