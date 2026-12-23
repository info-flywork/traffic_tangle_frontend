@Tags(['flow'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_tangle/core/ads/app_ads.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/game/game_session.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_event.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';

import 'support/game_flow_support.dart';

void main() {
  setUp(() => setUpGameFlow(prefs: progressPrefs()));

  testWidgets('süre bitince reklamla devam: +30 sn, altınsız, tek sefer', (
    t,
  ) async {
    final ready = AppAds.instance.rewardedReady;
    addTearDown(() => ready.value = false);
    final adButton = find.byIcon(Icons.ondemand_video_rounded);

    // Süreyi gerçekten bitirir (motor durumu dahil).
    Future<void> timeOut() async {
      final session = gameReady(t).session;
      final events = session.advanceTime(session.clock.remaining + 1);
      gameBloc(t).add(GameClockEvents(events));
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(gameReady(t).phase, GamePhase.outOfTime);
    }

    await pumpGameWith(t, const GameArgs.play(1));
    await untilGameReady(t);
    await snakeStepAny(t);
    await timeOut();
    expect(adButton, findsNothing, reason: 'reklam hazır değil');
    ready.value = true;
    await t.pump();
    expect(adButton, findsOneWidget);

    final coins = gameReady(t).coins;
    final cars = gameReady(t).snapshot.carsLeft;
    final moves = gameReady(t).snapshot.movesUsed;
    gameBloc(t).add(const GameExtraEarned());
    await t.pump();
    await t.pump();
    final s = gameReady(t);
    expect(s.phase, GamePhase.playing);
    expect(s.session.isPlaying, isTrue);
    expect(s.coins, coins);
    expect(s.snapshot.carsLeft, cars);
    expect(s.snapshot.movesUsed, moves);
    expect(s.snapshot.timeLeft, closeTo(GameConfig.extraTimeSeconds, 1));

    // ikinci kez bitince düğme yok, olay da işlenmez
    await timeOut();
    expect(adButton, findsNothing);
    gameBloc(t).add(const GameExtraEarned());
    await t.pump();
    expect(gameReady(t).phase, GamePhase.outOfTime);

    // yarım kayıttan dönünce hak yenilenmez, yeni denemede yenilenir
    final session = gameReady(t).session;
    expect(
      GameSession.fromJson(session.level, session.toJson()).adContinueUsed,
      isTrue,
    );
    expect(GameSession(session.level).adContinueUsed, isFalse);
    expect(t.takeException(), isNull);
  });
}
