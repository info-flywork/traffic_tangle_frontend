import 'dart:async';
import 'dart:convert';

import 'package:traffic_tangle/core/managers/shared_pref_manager.dart';
import 'package:traffic_tangle/data/model/progress/booster_type.dart';
import 'package:traffic_tangle/data/model/progress/level_result.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';
import 'package:traffic_tangle/data/model/progress/result_kind.dart';
import 'package:traffic_tangle/data/model/progress/saved_game.dart';
import 'package:traffic_tangle/data/repository/level_repository.dart';
import 'package:traffic_tangle/data/repository/progress_remote.dart';
import 'package:traffic_tangle/core/utils/app_clock.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/progress/lives.dart';
import 'package:traffic_tangle/domain/store/store_catalog.dart';

// AR-28: canlı — yerel kalıcı ilerleme; watchProgress her değişikliği aynı
// karede bütün ekranlara yayınlar (önbellek gerekmez).
/// Oyuncunun kalıcı ilerlemesi (SharedPreferences, JSON). Coin, yıldız,
/// güçlendirici stoğu ve yarım bölüm buradan değişir (AR-29); ekonomi
/// sabitleri [GameConfig]'te.
///
/// Yerel-önce: her değişiklik önce cihaza yazılır (oyun çevrimdışı da
/// oynanır), sonra [ProgressRemote] ile sunucuya gider (kuyruk,
/// `Idempotency-Key`). Sunucu ekonomide yetkilidir: cevaptaki `progress`,
/// kuyrukta bekleyen değişiklik kalmadıysa yerel kaydın üstüne yazılır.
/// Uçlar: `GET /me/bootstrap`, `GET|PATCH /me/progress`,
/// `POST /levels/:number/complete`, `POST /wallet/spend`,
/// `POST /boosters/:type/use`, `POST /buildings/:id/renew`. Yarım bölüm
/// yalnızca cihazda (design.json → clientSide).
class ProgressRepository {
  ProgressRepository(this._prefs, this._levels, this._remote) {
    _remote.onServerProgress = _applyServer;
  }

  static const progressKey = 'player_progress';
  static const savedGameKey = 'saved_game';

  /// Mağazanın yalnız yerel coin hareketi (paket +, güçlendirici alımı −).
  /// Sunucu bunları bilmez; sunucu kaydı uygulanırken bu fark korunur.
  static const storeCoinDeltaKey = 'store_coin_delta';

  final SharedPrefManager _prefs;
  final LevelRepository _levels;
  final ProgressRemote _remote;
  final StreamController<PlayerProgress> _changes =
      StreamController<PlayerProgress>.broadcast();
  PlayerProgress? _cache;

  /// Yerel kayıt sunucudakinden farklı olabilir (gönderilmemiş / reddedilmiş
  /// değişiklik): kuyruk boşalınca sunucudan tazelenir.
  bool _serverStale = false;
  // Uygulama ömrü boyunca (singleton) açık kalır
  // ignore: cancel_subscriptions
  StreamSubscription<int>? _pendingSub;
  int _pending = 0;
  int _inFlight = 0;

  /// Şu anki ilerleme (senkron; splash ve testler için).
  PlayerProgress get current => _cache ??= _read();

  /// Canlı ilerleme: önce şu anki değer, sonra her değişiklik.
  Stream<PlayerProgress> watchProgress() async* {
    yield current;
    yield* _changes.stream;
  }

  /// Can durumu (yenilenme hesaba katılmış).
  LivesStatus get lives => Lives.status(current, AppClock.now());

  /// Kaybedilen bölüm: bir can düşer (yalnız cihazda).
  Future<void> loseLife() => _write(Lives.lose(current, AppClock.now()));

  /// Ödüllü reklam: bir can eklenir (yalnız cihazda).
  Future<void> gainLife() => _write(Lives.gain(current, AppClock.now()));

  /// Mağaza: coin karşılığı canları doldurur. Dolu ya da coin yetmezse false.
  Future<bool> buyLivesRefill() async {
    final p = Lives.refill(current, AppClock.now());
    final price = GameConfig.livesRefillPrice;
    if (p.lives >= GameConfig.maxLives || p.coins < price) return false;
    await _addStoreCoinDelta(-price);
    await _write(Lives.fill(p).copyWith(coins: p.coins - price));
    return true;
  }

  /// Bölüm bitti: +5 coin; ilk bitişte +1 yıldız, dünya sonunda +500 ve
  /// güçlendiricilerden +1, 200. bölümde +1000. Sıradaki bölüm açılır, yarım
  /// kayıt silinir.
  Future<LevelResult> completeLevel(
    int levelNumber, {
    required int movesUsed,
    int durationMs = 0,
    int goldTiles = 0,
  }) async {
    final p = current;
    final first = !p.completedLevels.contains(levelNumber);
    final worldEnd = levelNumber % GameConfig.levelsPerWorld == 0;
    final finale = first && levelNumber == GameConfig.levelCount;
    final world = first && worldEnd && !finale;
    final kind = finale
        ? ResultKind.finale
        : (world ? ResultKind.world : ResultKind.level);
    final worldBonus = world ? GameConfig.worldReward : 0;
    final finaleBonus = finale ? GameConfig.finaleReward : 0;
    final stars = first ? GameConfig.starsPerLevel : 0;
    final boosters = first && worldEnd ? GameConfig.boosterPerWorld : 0;
    final bonus = levelNumber % 5 == 0 ? goldTiles.clamp(0, 3) : 0;
    final earned = GameConfig.levelReward + bonus + worldBonus + finaleBonus;
    final next = (levelNumber + 1).clamp(1, GameConfig.levelCount);
    final updated = p.copyWith(
      coins: p.coins + earned,
      stars: p.stars + stars,
      completedLevels: first
          ? [...p.completedLevels, levelNumber]
          : p.completedLevels,
      highestUnlockedLevel: next > p.highestUnlockedLevel
          ? next
          : p.highestUnlockedLevel,
      lastPlayedLevel: next,
      freezeTimeCount: p.freezeTimeCount + boosters,
      magicWandCount: p.magicWandCount + boosters,
    );
    await _write(updated);
    _push(
      () => _remote.completeLevel(
        levelNumber,
        movesUsed: movesUsed,
        durationMs: durationMs,
        goldTiles: bonus,
      ),
    );
    await clearSavedGame();
    String? nextWorldName;
    if (world) {
      final worlds = await _levels.listWorlds();
      final nextNumber = levelNumber ~/ GameConfig.levelsPerWorld + 1;
      for (final w in worlds) {
        if (w.number == nextNumber) nextWorldName = w.name;
      }
    }
    return LevelResult(
      levelNumber: levelNumber,
      movesUsed: movesUsed,
      starsEarned: stars,
      coinsEarned: GameConfig.levelReward + bonus,
      worldBonus: worldBonus,
      finaleBonus: finaleBonus,
      coinBalance: updated.coins,
      kind: kind,
      nextWorldName: nextWorldName,
    );
  }

  /// Coin harcar (ipucu, renk kutusu, ek süre / hamle). Yetersizse false,
  /// düşüm yok. Fiyat sunucuda yeniden hesaplanır (yetkili).
  Future<bool> spendCoins(
    int amount,
    SpendReason reason, {
    required int levelNumber,
  }) async {
    final p = current;
    if (amount <= 0) return true;
    if (p.coins < amount) return false;
    await _write(p.copyWith(coins: p.coins - amount));
    _push(() => _remote.spend(reason, levelNumber: levelNumber));
    return true;
  }

  /// Stoktan güçlendirici (Süreyi Dondur / Sihirli Çubuk). Stok 0 → false.
  Future<bool> useBooster(BoosterType type, {required int levelNumber}) async {
    final p = current;
    switch (type) {
      case BoosterType.freezeTime:
        if (p.freezeTimeCount <= 0) return false;
        await _write(p.copyWith(freezeTimeCount: p.freezeTimeCount - 1));
      case BoosterType.magicWand:
        if (p.magicWandCount <= 0) return false;
        await _write(p.copyWith(magicWandCount: p.magicWandCount - 1));
      case BoosterType.colorBox:
        if (p.colorBoxCount <= 0) return false;
        await _write(p.copyWith(colorBoxCount: p.colorBoxCount - 1));
      case BoosterType.hint:
        if (p.hintCount <= 0) return false;
        await _write(p.copyWith(hintCount: p.hintCount - 1));
      case BoosterType.extraTime:
        throw ArgumentError.value(type, 'type', 'stoklu güçlendirici değil');
    }
    // Renk Kutusu / İpucu stoğu yalnız yerel (sunucu ucu yok).
    if (type == BoosterType.freezeTime || type == BoosterType.magicWand) {
      _push(() => _remote.useBooster(type, levelNumber: levelNumber));
    }
    return true;
  }

  /// Mağaza: güçlendiriciyi coin ile stoğa ekler. Coin yetmezse false.
  /// Yalnız yerel (sunucu ucu henüz yok).
  Future<bool> buyBooster(
    BoosterType type,
    int price, {
    int quantity = 1,
  }) async {
    final p = current;
    if (p.coins < price) return false;
    await _addStoreCoinDelta(-price);
    final c = p.copyWith(coins: p.coins - price);
    await _write(switch (type) {
      BoosterType.freezeTime => c.copyWith(
        freezeTimeCount: p.freezeTimeCount + quantity,
      ),
      BoosterType.magicWand => c.copyWith(
        magicWandCount: p.magicWandCount + quantity,
      ),
      BoosterType.colorBox => c.copyWith(
        colorBoxCount: p.colorBoxCount + quantity,
      ),
      BoosterType.hint => c.copyWith(hintCount: p.hintCount + quantity),
      BoosterType.extraTime => throw ArgumentError.value(type, 'type'),
    });
    return true;
  }

  /// Mağaza: gerçek parayla alınan ürünün içeriğini ekler. Şimdilik yalnız
  /// yerel; ödeme ve sunucu doğrulaması bağlanınca sunucu yetkili olacak.
  Future<void> grantProduct(
    StoreProduct product, {
    bool starter = false,
  }) async {
    final p = current;
    final now = AppClock.now().millisecondsSinceEpoch;
    final start = p.unlimitedUntil > now ? p.unlimitedUntil : now;
    await _addStoreCoinDelta(product.totalCoins);
    await _write(
      p.copyWith(
        coins: p.coins + product.totalCoins,
        colorBoxCount: p.colorBoxCount + product.colorBox,
        unlimitedUntil: product.unlimitedHours == 0
            ? null
            : start + Duration(hours: product.unlimitedHours).inMilliseconds,
        lives: product.unlimitedHours > 0 ? GameConfig.maxLives : null,
        livesUpdatedAtMs: product.unlimitedHours > 0 ? 0 : null,
        freezeTimeCount: p.freezeTimeCount + product.freezeTime,
        magicWandCount: p.magicWandCount + product.magicWand,
        starterPackBought: starter || p.starterPackBought,
      ),
    );
  }

  /// Yalnızca yerel coin kazanımı (sunucuya gitmez; testler / önizleme).
  Future<void> addCoins(int amount) async {
    final p = current;
    await _write(p.copyWith(coins: p.coins + amount));
  }

  Future<void> setLastPlayedLevel(int level) async {
    if (current.lastPlayedLevel == level) return;
    await _write(current.copyWith(lastPlayedLevel: level));
    _push(() => _remote.patchProgress(lastPlayedLevel: level));
  }

  Future<void> markTutorialSeen() async {
    if (current.tutorialSeen) return;
    await _write(current.copyWith(tutorialSeen: true));
    _push(() => _remote.patchProgress(tutorialSeen: true));
  }

  Future<void> markFinaleShown() async {
    if (current.finaleShown) return;
    await _write(current.copyWith(finaleShown: true));
    _push(() => _remote.patchProgress(finaleShown: true));
  }

  /// Bina yenilendi (CityRepository çağırır): kayıt + ödül tek yazımda,
  /// sonra `POST /buildings/:id/renew`.
  /// Binayı yeniler: [cost] yıldız harcanır, ödül coin'i eklenir.
  Future<void> renewBuilding(
    String id, {
    required int reward,
    required int cost,
  }) async {
    final p = current;
    if (p.renewedBuildingIds.contains(id)) return;
    await _write(
      p.copyWith(
        stars: p.stars - cost,
        coins: p.coins + reward,
        renewedBuildingIds: [...p.renewedBuildingIds, id],
      ),
    );
    _push(() => _remote.renewBuilding(id));
  }

  /// Sunucudaki sıradaki bina (`GET /city/next-building`); mock modunda ya da
  /// ağ yoksa null döner ve [hasServer] false'tur.
  bool get hasServer => _remote.isEnabled;

  Future<String?> fetchServerNextBuildingId() async =>
      (await _remote.fetchNextBuilding())?.id;

  /// Sunucuyla eşitler (PlayerSession, giriş sonrası; splash'i bekletmez).
  /// Kuyrukta bekleyen değişiklik varsa önce onlar gider, sonra tazelenir.
  Future<void> syncFromServer({bool bootstrap = true}) async {
    if (!_remote.isEnabled) return;
    _watchPending();
    if (await _remote.watchPending().first > 0) {
      _serverStale = true;
      return;
    }
    try {
      final server = bootstrap
          ? await _remote.fetchBootstrap()
          : await _remote.fetchProgress();
      if (server != null) await _applyServer(server);
    } on Object {
      // Ağ yok / sunucu hatası: yerel kayıtla devam, sonra yeniden
      _serverStale = true;
    }
  }

  /// Değişikliği sunucuya gönderir; oyun beklemez (yerel kayıt zaten yazıldı).
  void _push(Future<void> Function() send) {
    if (!_remote.isEnabled) return;
    _watchPending();
    // Cevap uygulanana kadar yerel kayıt sunucudan farklı sayılır
    _serverStale = true;
    _inFlight++;
    unawaited(
      send()
          .catchError((Object _) {
            // Kalıcı ret (ör. INSUFFICIENT_COINS): sunucudaki doğru hal gelsin
            if (_pending == 0) unawaited(syncFromServer(bootstrap: false));
          })
          .whenComplete(() => _inFlight--),
    );
  }

  void _watchPending() {
    _pendingSub ??= _remote.watchPending().listen((n) {
      final drained = _pending > 0 && n == 0;
      _pending = n;
      // Bu oturumda gönderilenlerin cevabı kendisi uygulanır; tazeleme
      // yalnızca sonradan (çevrimdışı bekleyip) gidenler için
      if (drained && _serverStale && _inFlight == 0) {
        unawaited(syncFromServer(bootstrap: false));
      }
    });
  }

  /// Sunucu yetkili: bekleyen değişiklik yoksa yerel kaydın üstüne yazılır.
  Future<void> _applyServer(PlayerProgress server) async {
    if (await _remote.watchPending().first > 0) {
      _serverStale = true;
      return;
    }
    _serverStale = false;
    final merged = _mergeServer(server);
    if (merged != current) await _write(merged);
  }

  /// Sunucu ekonomide yetkili, ama mağaza (henüz) yalnız yerel: güçlendirici
  /// stokları cihazdaki haliyle kalır, mağazanın coin farkı sunucu bakiyesine
  /// eklenir. Böylece bölüm sonu cevabı satın alımları silmez.
  PlayerProgress _mergeServer(PlayerProgress server) {
    final local = current;
    final delta = _prefs.prefs.getInt(storeCoinDeltaKey) ?? 0;
    final coins = server.coins + delta;
    return server.copyWith(
      coins: coins < 0 ? 0 : coins,
      freezeTimeCount: local.freezeTimeCount,
      magicWandCount: local.magicWandCount,
      colorBoxCount: local.colorBoxCount,
      hintCount: local.hintCount,
      unlimitedUntil: local.unlimitedUntil,
      lives: local.lives,
      livesUpdatedAtMs: local.livesUpdatedAtMs,
      starterPackBought: server.starterPackBought || local.starterPackBought,
    );
  }

  Future<void> _addStoreCoinDelta(int amount) async {
    final now = _prefs.prefs.getInt(storeCoinDeltaKey) ?? 0;
    await _prefs.prefs.setInt(storeCoinDeltaKey, now + amount);
  }

  /// Yarım kalan bölüm (yoksa null; bozuk kayıt silinir).
  Future<SavedGame?> getSavedGame() async {
    final raw = _prefs.prefs.getString(savedGameKey);
    if (raw == null) return null;
    try {
      return SavedGame.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      await clearSavedGame();
      return null;
    }
  }

  bool get hasSavedGame => _prefs.prefs.containsKey(savedGameKey);

  Future<void> saveGame(SavedGame game) =>
      _prefs.prefs.setString(savedGameKey, jsonEncode(game.toJson()));

  Future<void> clearSavedGame() => _prefs.prefs.remove(savedGameKey);

  PlayerProgress _read() {
    final raw = _prefs.prefs.getString(progressKey);
    if (raw == null) return const PlayerProgress();
    try {
      return PlayerProgress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return const PlayerProgress();
    }
  }

  Future<void> _write(PlayerProgress progress) async {
    _cache = progress;
    _changes.add(progress);
    await _prefs.prefs.setString(progressKey, jsonEncode(progress.toJson()));
  }
}
