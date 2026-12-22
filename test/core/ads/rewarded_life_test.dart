import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traffic_tangle/core/ads/rewarded_life.dart';
import 'package:traffic_tangle/core/managers/shared_pref_manager.dart';
import 'package:traffic_tangle/core/utils/app_clock.dart';
import 'package:traffic_tangle/core/widgets/app_lives.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';
import 'package:traffic_tangle/data/repository/level_repository.dart';
import 'package:traffic_tangle/data/repository/progress_remote.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/progress/lives.dart';

void main() {
  final t0 = DateTime(2026, 12, 22, 12);

  group('Lives.gain', () {
    test('boş canda +1', () {
      var p = const PlayerProgress();
      for (var i = 0; i < GameConfig.maxLives; i++) {
        p = Lives.lose(p, t0);
      }
      expect(Lives.gain(p, t0).lives, 1);
    });

    test('dolu canda değişmez', () {
      expect(Lives.gain(const PlayerProgress(), t0).lives, GameConfig.maxLives);
    });

    test('son can eklenince yenilenme saati durur', () {
      final p = Lives.lose(const PlayerProgress(), t0);
      final g = Lives.gain(p, t0);
      expect(g.lives, GameConfig.maxLives);
      expect(g.livesUpdatedAtMs, 0);
    });
  });

  group('RewardedLife', () {
    late ProgressRepository repo;

    setUp(() async {
      AppClock.now = () => t0;
      SharedPreferences.setMockInitialValues({});
      await SharedPrefManager.instance.init();
      repo = ProgressRepository(
        SharedPrefManager.instance,
        LevelRepository(loadAsset: (p) => File(p).readAsString()),
        LocalProgressRemote(),
      );
      for (var i = 0; i < GameConfig.maxLives; i++) {
        await repo.loseLife();
      }
      expect(repo.lives.isEmpty, isTrue);
    });

    tearDown(() => AppClock.now = DateTime.now);

    test('reklam sonuna kadar izlendi (ödül kazanıldı): +1 can', () async {
      final ok = await RewardedLife(repo, showAd: () async => true).claim();
      expect(ok, isTrue);
      expect(repo.lives.count, 1);
    });

    test('reklam yarıda kapandı ya da hazır değil: can verilmez', () async {
      final ok = await RewardedLife(repo, showAd: () async => false).claim();
      expect(ok, isFalse);
      expect(repo.lives.count, 0);
    });
  });

  group('NoLivesDialog reklam düğmesi', () {
    Future<void> pump(WidgetTester t, ValueNotifier<bool> ready) =>
        t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NoLivesDialog(
                rewardedReady: ready,
                watchAd: () async => false,
              ),
            ),
          ),
        );

    testWidgets('yalnız reklam hazırken görünür', (t) async {
      final ready = ValueNotifier(false);
      addTearDown(ready.dispose);
      await pump(t, ready);
      expect(find.byIcon(Icons.ondemand_video_rounded), findsNothing);
      ready.value = true;
      await t.pump();
      expect(find.byIcon(Icons.ondemand_video_rounded), findsOneWidget);
      ready.value = false;
      await t.pump();
      expect(find.byIcon(Icons.ondemand_video_rounded), findsNothing);
    });
  });
}
