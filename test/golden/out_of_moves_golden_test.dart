@Tags(['golden'])
library;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:traffic_tangle/core/ads/app_ads.dart';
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

  testWidgets('out_of_moves golden', (tester) async {
    final bloc = _MockGameBloc();
    final state = gameFixture(
      figmaBoard(),
      phase: GamePhase.outOfTime,
      coins: 400,
    );
    whenListen(bloc, Stream<GameState>.value(state), initialState: state);
    await pumpGolden(
      tester,
      BlocProvider<GameBloc>.value(value: bloc, child: const GameView()),
    );
    await expectGolden(find.byType(MaterialApp), 'goldens/out_of_moves.png');
    expectFitsOnePage(tester);
    expectNoInvisibleBoxes(tester);
  });

  testWidgets('süre bitti, reklam hazır golden', (tester) async {
    AppAds.instance.rewardedReady.value = true;
    addTearDown(() => AppAds.instance.rewardedReady.value = false);
    final bloc = _MockGameBloc();
    final state = gameFixture(figmaBoard(), phase: GamePhase.outOfTime);
    whenListen(bloc, Stream<GameState>.value(state), initialState: state);
    await pumpGolden(
      tester,
      BlocProvider<GameBloc>.value(value: bloc, child: const GameView()),
    );
    await expectGolden(find.byType(MaterialApp), 'goldens/out_of_time_ad.png');
    expectFitsOnePage(tester);
    expectNoInvisibleBoxes(tester);
  });
}
