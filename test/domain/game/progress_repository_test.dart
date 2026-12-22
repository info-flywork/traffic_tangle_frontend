import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traffic_tangle/core/managers/shared_pref_manager.dart';
import 'package:traffic_tangle/data/model/progress/booster_type.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';
import 'package:traffic_tangle/data/model/progress/result_kind.dart';
import 'package:traffic_tangle/data/model/progress/saved_game.dart';
import 'package:traffic_tangle/data/repository/level_repository.dart';
import 'package:traffic_tangle/data/repository/progress_remote.dart';
import 'package:traffic_tangle/data/repository/progress_repository.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/game/game_session.dart';
import 'package:traffic_tangle/domain/game/level_generator.dart';

import 'package:traffic_tangle/domain/store/store_catalog.dart';
import 'package:traffic_tangle/domain/progress/lives.dart';

void main() {
  late ProgressRepository repo;
  late LevelRepository levels;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SharedPrefManager.instance.init();
    levels = LevelRepository(loadAsset: (p) => File(p).readAsString());
    repo = ProgressRepository(
      SharedPrefManager.instance,
      levels,
      LocalProgressRemote(),
    );
  });

  test('Karo altınları sonuca ve bakiyeye bir kez eklenir', () async {
    final start = repo.current.coins;
    final result = await repo.completeLevel(5, movesUsed: 12, goldTiles: 2);
    expect(result.coinsEarned, GameConfig.levelReward + 2);
    expect(repo.current.coins, start + result.coinsEarned);
    expect(result.coinBalance, repo.current.coins);
  });
  test('Boost paketi üç güçlendiriciden ikişer adet verir', () async {
    final pack = StoreCatalog.bundles.singleWhere((p) => p.id == 'tt_boost_v1');
    final before = repo.current;
    await repo.grantProduct(pack);
    final after = repo.current;
    expect(after.coins - before.coins, 6600);
    expect(pack.unlimitedHours, 1);
    expect(after.freezeTimeCount - before.freezeTimeCount, 2);
    expect(after.magicWandCount - before.magicWandCount, 2);
    expect(after.colorBoxCount - before.colorBoxCount, 2);
  });

  test('Mega paket bonus, stok, süre ve kayıt', () async {
    final p = StoreCatalog.bundles.firstWhere((p) => p.unlimitedHours == 3);
    final old = repo.current;
    await repo.grantProduct(p);
    final after = repo.current;
    expect(after.coins, old.coins + 11000);
    expect(after.magicWandCount, old.magicWandCount + 3);
    expect(after.freezeTimeCount, old.freezeTimeCount + 3);
    expect(after.colorBoxCount, old.colorBoxCount + 3);
    expect(PlayerProgress.fromJson(after.toJson()), after);
    final end = DateTime.fromMillisecondsSinceEpoch(after.unlimitedUntil);
    expect(
      Lives.lose(after, end.subtract(const Duration(seconds: 1))).lives,
      5,
    );
    expect(Lives.lose(after, end).lives, 4);
    await repo.grantProduct(p);
    expect(
      repo.current.unlimitedUntil - after.unlimitedUntil,
      const Duration(hours: 3).inMilliseconds,
    );
  });

  test('yeni oyuncu: 300 coin, stoklar 2 / 1', () {
    expect(repo.current.coins, GameConfig.startCoins);
    expect(repo.current.freezeTimeCount, GameConfig.startFreezeTime);
    expect(repo.current.magicWandCount, GameConfig.startMagicWand);
  });

  test(
    'bölüm bitişi: ilk kez +1 yıldız +5 coin, tekrar oynamada yalnız coin',
    () async {
      final first = await repo.completeLevel(9, movesUsed: 9);
      expect(first.starsEarned, 1);
      expect(first.coinBalance, 305);
      expect(first.kind, ResultKind.level);
      expect(repo.current.highestUnlockedLevel, 10);
      expect(repo.current.lastPlayedLevel, 10);
      final again = await repo.completeLevel(9, movesUsed: 12);
      expect(again.starsEarned, 0);
      expect(again.coinBalance, 310);
      expect(repo.current.stars, 1);
    },
  );

  test('50. bölüm: dünya bonusu, sonraki kasaba, güçlendirici +1', () async {
    final r = await repo.completeLevel(50, movesUsed: 20);
    expect(r.kind, ResultKind.world);
    expect(r.worldBonus, GameConfig.worldReward);
    expect(r.nextWorldName, 'Karlı Köy');
    expect(r.coinBalance, 300 + 5 + 500);
    expect(repo.current.freezeTimeCount, GameConfig.startFreezeTime + 1);
  });

  test('200. bölüm: final bonusu', () async {
    final r = await repo.completeLevel(200, movesUsed: 70);
    expect(r.kind, ResultKind.finale);
    expect(r.finaleBonus, GameConfig.finaleReward);
    expect(repo.current.highestUnlockedLevel, 200);
  });

  test('coin harcama yetersizse düşmez; stok 0 → false', () async {
    expect(
      await repo.spendCoins(150, SpendReason.colorBox, levelNumber: 9),
      isTrue,
    );
    expect(repo.current.coins, 150);
    expect(
      await repo.spendCoins(200, SpendReason.hint, levelNumber: 9),
      isFalse,
    );
    expect(repo.current.coins, 150);
    expect(
      await repo.useBooster(BoosterType.magicWand, levelNumber: 9),
      isTrue,
    );
    expect(
      await repo.useBooster(BoosterType.magicWand, levelNumber: 9),
      isFalse,
    );
  });

  test('watchProgress anında güncel değeri ve değişiklikleri verir', () async {
    final seen = <PlayerProgress>[];
    final sub = repo.watchProgress().listen(seen.add);
    await Future<void>.delayed(Duration.zero);
    await repo.addCoins(GameConfig.buildingRenewReward);
    await Future<void>.delayed(Duration.zero);
    expect(seen.map((p) => p.coins), [300, 500]);
    await sub.cancel();
  });

  test('yarım bölüm kaydedilir, yüklenir, bölüm bitince silinir', () async {
    final session = GameSession(HandmadeLevels.b09)
      ..play(const SlideMove(2, -1));
    await repo.saveGame(
      SavedGame(
        levelNumber: 9,
        movesUsed: session.movesUsed,
        carsExited: session.carsExited,
        board: session.toJson(),
        savedAt: DateTime.utc(2026, 11, 24),
      ),
    );
    final saved = await repo.getSavedGame();
    final restored = GameSession.fromJson(HandmadeLevels.b09, saved!.board);
    expect(restored.snapshot, session.snapshot);
    await repo.completeLevel(9, movesUsed: 17);
    expect(await repo.getSavedGame(), isNull);
  });

  test('LevelRepository: bölüm ve dünya kataloğu', () async {
    final level = await levels.getLevel(50);
    expect(level.number, 50);
    expect(await levels.listWorlds(), hasLength(GameConfig.worldCount));
    expect((await levels.worldOf(51)).number, 2);
  });

  test(
    'sunucu cevabı mağaza alımlarını silmez (stok + coin farkı kalır)',
    () async {
      final remote = LocalProgressRemote();
      final r = ProgressRepository(SharedPrefManager.instance, levels, remote);
      await r.buyBooster(BoosterType.magicWand, 250, quantity: 3);
      final before = r.current;
      // Sunucu alımı bilmez: kendi bakiyesi (alımsız) + bölüm ödülü, stok 0.
      final server = before.copyWith(
        coins: GameConfig.startCoins + 5,
        magicWandCount: 0,
        freezeTimeCount: 0,
      );
      await remote.onServerProgress!(server);
      expect(r.current.magicWandCount, before.magicWandCount);
      expect(r.current.freezeTimeCount, before.freezeTimeCount);
      expect(r.current.coins, GameConfig.startCoins + 5 - 250);
    },
  );
}
