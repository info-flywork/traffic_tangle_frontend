import 'package:traffic_tangle/core/base/model/base_model.dart';
import 'package:traffic_tangle/core/network/network_manager.dart';
import 'package:traffic_tangle/core/store/mutation_queue.dart';
import 'package:traffic_tangle/core/utils/enum/request_type.dart';
import 'package:traffic_tangle/data/model/building/building.dart';
import 'package:traffic_tangle/data/model/progress/booster_type.dart';
import 'package:traffic_tangle/data/model/progress/player_progress.dart';

/// Sunucunun yetkili ilerlemesini yerele yazan geri çağırım
/// (ProgressRepository).
typedef ServerProgressSink = Future<void> Function(PlayerProgress progress);

/// Oyuncu ilerlemesinin sunucu tarafı (backend `game` modülü). Yerel-önce:
/// [ProgressRepository] değişikliği önce cihaza yazar, sonra buradan sunucuya
/// gönderir. Değişiklikler [MutationQueue]'dan geçer (çevrimdışıysa diskte
/// bekler, `Idempotency-Key` ile tekrar gönderilir); cevaptaki `progress`
/// sunucu yetkili olduğu için yerel kaydın üstüne yazılır.
abstract class ProgressRemote {
  /// Mock modunda (testler, golden, önizleme) false: oyun yalnızca yerelde.
  bool get isEnabled;

  /// Cevaptaki güncel ilerleme buraya verilir (ProgressRepository bağlar).
  ServerProgressSink? onServerProgress;

  /// Açılış verisi: `GET /me/bootstrap` → ilerleme.
  Future<PlayerProgress?> fetchBootstrap();

  /// `GET /me/progress`.
  Future<PlayerProgress?> fetchProgress();

  /// `GET /city/next-building` (hepsi yenilendiyse null).
  Future<Building?> fetchNextBuilding();

  /// `PATCH /me/progress` — son oynanan bölüm ve tek yönlü bayraklar.
  Future<void> patchProgress({
    int? lastPlayedLevel,
    bool tutorialSeen = false,
    bool finaleShown = false,
  });

  /// `POST /levels/:number/complete`.
  Future<void> completeLevel(
    int levelNumber, {
    required int movesUsed,
    required int durationMs,
    int goldTiles = 0,
  });

  /// `POST /wallet/spend` — fiyat sunucuda.
  Future<void> spend(SpendReason reason, {required int levelNumber});

  /// `POST /boosters/:type/use`.
  Future<void> useBooster(BoosterType type, {required int levelNumber});

  /// `POST /buildings/:id/renew`.
  Future<void> renewBuilding(String id);

  /// Kuyrukta gönderilmeyi bekleyen değişiklik sayısı.
  Stream<int> watchPending();
}

/// Sunucunun bildiği harcama nedenleri (`/wallet/spend` → `reason`).
enum SpendReason {
  hint('hint'),
  colorBox('color_box'),
  extraTime('extra_time'),
  extraMoves('extra_moves');

  const SpendReason(this.value);
  final String value;
}

/// Mock modu: sunucu yok, ilerleme yalnızca cihazda.
class LocalProgressRemote implements ProgressRemote {
  @override
  bool get isEnabled => false;

  @override
  ServerProgressSink? onServerProgress;

  @override
  Future<PlayerProgress?> fetchBootstrap() async => null;

  @override
  Future<PlayerProgress?> fetchProgress() async => null;

  @override
  Future<Building?> fetchNextBuilding() async => null;

  @override
  Future<void> patchProgress({
    int? lastPlayedLevel,
    bool tutorialSeen = false,
    bool finaleShown = false,
  }) async {}

  @override
  Future<void> completeLevel(
    int levelNumber, {
    required int movesUsed,
    required int durationMs,
    int goldTiles = 0,
  }) async {}

  @override
  Future<void> spend(SpendReason reason, {required int levelNumber}) async {}

  @override
  Future<void> useBooster(BoosterType type, {required int levelNumber}) async {}

  @override
  Future<void> renewBuilding(String id) async {}

  @override
  Stream<int> watchPending() => Stream.value(0);
}

/// Gerçek API: okumalar doğrudan, değişiklikler kuyruktan.
class ApiProgressRemote implements ProgressRemote {
  ApiProgressRemote(this._network, this._queue);

  final NetworkManager _network;
  final MutationQueue _queue;

  @override
  bool get isEnabled => true;

  @override
  ServerProgressSink? onServerProgress;

  @override
  Future<PlayerProgress?> fetchBootstrap() async {
    final r = await _network.send<_Bootstrap>(
      path: '/me/bootstrap',
      method: RequestType.get,
      parserModel: _Bootstrap.fromJson,
    );
    return r?.progress;
  }

  @override
  Future<PlayerProgress?> fetchProgress() => _network.send<PlayerProgress>(
    path: '/me/progress',
    method: RequestType.get,
    parserModel: PlayerProgress.fromJson,
  );

  @override
  Future<Building?> fetchNextBuilding() async {
    final r = await _network.send<_NextBuilding>(
      path: '/city/next-building',
      method: RequestType.get,
      parserModel: _NextBuilding.fromJson,
    );
    return r?.building;
  }

  @override
  Future<void> patchProgress({
    int? lastPlayedLevel,
    bool tutorialSeen = false,
    bool finaleShown = false,
  }) => _queue.send(
    method: RequestType.patch,
    path: '/me/progress',
    body: {
      'last_played_level': ?lastPlayedLevel,
      if (tutorialSeen) 'tutorial_seen': true,
      if (finaleShown) 'finale_shown': true,
    },
    onDone: _applyProgress(atRoot: true),
  );

  @override
  Future<void> completeLevel(
    int levelNumber, {
    required int movesUsed,
    required int durationMs,
    int goldTiles = 0,
  }) => _queue.send(
    method: RequestType.post,
    path:
        '/levels/$levelNumber/complete${goldTiles > 0 ? '?gold_tiles=$goldTiles' : ''}',
    body: {
      'moves_used': movesUsed,
      'duration_ms': durationMs,
    },
    onDone: _applyProgress(),
  );

  @override
  Future<void> spend(SpendReason reason, {required int levelNumber}) =>
      _queue.send(
        method: RequestType.post,
        path: '/wallet/spend',
        body: {'reason': reason.value, 'level_number': levelNumber},
        onDone: _applyProgress(),
      );

  @override
  Future<void> useBooster(BoosterType type, {required int levelNumber}) {
    final name = switch (type) {
      BoosterType.freezeTime => 'freeze_time',
      BoosterType.magicWand => 'magic_wand',
      _ => throw ArgumentError.value(type, 'type', 'stoklu güçlendirici değil'),
    };
    return _queue.send(
      method: RequestType.post,
      path: '/boosters/$name/use',
      body: {'level_number': levelNumber},
      onDone: _applyProgress(),
    );
  }

  @override
  Future<void> renewBuilding(String id) => _queue.send(
    method: RequestType.post,
    path: '/buildings/$id/renew',
    body: const {},
    onDone: _applyProgress(),
  );

  @override
  Stream<int> watchPending() => _queue.watchPending();

  /// Cevaptaki `progress` (PATCH'te cevabın kendisi) yerel kayda.
  Future<void> Function(Object? data) _applyProgress({bool atRoot = false}) =>
      (data) async {
        if (data is! Map<String, dynamic>) return;
        final raw = atRoot ? data : data['progress'];
        if (raw is! Map<String, dynamic>) return;
        await onServerProgress?.call(PlayerProgress.fromJson(raw));
      };
}

class _Bootstrap implements BaseModel<_Bootstrap> {
  const _Bootstrap(this.progress);

  factory _Bootstrap.fromJson(Map<String, dynamic> json) => _Bootstrap(
    PlayerProgress.fromJson(json['progress'] as Map<String, dynamic>),
  );

  final PlayerProgress progress;

  @override
  _Bootstrap fromJson(Map<String, dynamic> json) => _Bootstrap.fromJson(json);

  @override
  Map<String, dynamic> toJson() => {'progress': progress.toJson()};
}

class _NextBuilding implements BaseModel<_NextBuilding> {
  const _NextBuilding(this.building);

  factory _NextBuilding.fromJson(Map<String, dynamic> json) {
    final raw = json['building'];
    return _NextBuilding(
      raw is Map<String, dynamic> ? Building.fromJson(raw) : null,
    );
  }

  final Building? building;

  @override
  _NextBuilding fromJson(Map<String, dynamic> json) =>
      _NextBuilding.fromJson(json);

  @override
  Map<String, dynamic> toJson() => {'building': building?.toJson()};
}
