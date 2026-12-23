import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:traffic_tangle/core/ads/app_ads.dart';
import 'package:traffic_tangle/core/game/game_feedback.dart';
import 'package:traffic_tangle/core/game/level_clock_controller.dart';
import 'package:traffic_tangle/core/sound/sound_manager.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_bloc.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_event.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/view/game_view.dart';

import '../../../golden/support/game_fixtures.dart';

class _MockBloc extends MockBloc<GameEvent, GameState> implements GameBloc {}

class _MockFeedback extends Mock implements GameFeedback {}

class _MockSound extends Mock implements SoundManager {}

void main() {
  late _MockBloc bloc;
  late _MockSound sound;
  late LevelClockController clock;

  setUp(() {
    AppAds.instance.rewardedReady.value = true;
    bloc = _MockBloc();
    sound = _MockSound();
    final feedback = _MockFeedback();
    when(() => bloc.feedback).thenReturn(feedback);
    when(() => bloc.isClosed).thenReturn(false);
    when(() => feedback.sound).thenReturn(sound);
  });
  tearDown(() => AppAds.instance.rewardedReady.value = false);

  Future<void> tapAd(WidgetTester t, Future<bool> Function() watchAd) async {
    clock = LevelClockController(vsync: t, onEvents: (_) {});
    addTearDown(clock.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<GameBloc>.value(
            value: bloc,
            child: GameModalCard(
              state: gameFixture(b09, phase: GamePhase.outOfTime),
              clock: clock,
              onSettings: () {},
              watchAd: watchAd,
            ),
          ),
        ),
      ),
    );
    await t.tap(find.byIcon(Icons.ondemand_video_rounded));
    await t.pump();
  }

  testWidgets('sonuna kadar izlenince hak verilir, müzik reklamda susar', (
    t,
  ) async {
    final ad = Completer<bool>();
    await tapAd(t, () => ad.future);
    verify(sound.stopMusic).called(1);
    verifyNever(sound.startMusic);
    verifyNever(() => bloc.add(const GameExtraEarned()));
    ad.complete(true);
    await t.pump();
    verify(sound.startMusic).called(1);
    verify(() => bloc.add(const GameExtraEarned())).called(1);
  });

  testWidgets('yarıda kapanınca hak verilmez, müzik geri gelir', (t) async {
    await tapAd(t, () async => false);
    await t.pump(const Duration(milliseconds: 300));
    verify(sound.startMusic).called(1);
    verifyNever(() => bloc.add(const GameExtraEarned()));
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('reklam hata verirse oyun kilitlenmez', (t) async {
    await tapAd(t, () => Future.error(Exception('x')));
    await t.pump(const Duration(milliseconds: 300));
    verify(sound.startMusic).called(1);
    verifyNever(() => bloc.add(const GameExtraEarned()));
    expect(t.takeException(), isNull);
    await t.pump(const Duration(seconds: 6));
  });
}
