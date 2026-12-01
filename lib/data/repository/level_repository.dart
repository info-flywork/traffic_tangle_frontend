import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:traffic_tangle/data/model/world/world.dart';
import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/game/level.dart';

// AR-28: canlı — salt okunur yerel katalog; ilk okumadan sonra bellekte.
/// Bölüm ve dünya kataloğu: `assets/levels/levels.json` (200 bölüm,
/// `tool/generate_levels.dart` üretir, çözücüyle doğrulanmış) ve
/// `assets/data/worlds.json` (10 kasaba). İlk okumadan sonra bellekte.
///
/// Uçlar (ileride backend): `GET /levels/:number`, `GET /worlds`.
class LevelRepository {
  LevelRepository({Future<String> Function(String path)? loadAsset})
    : _loadAsset = loadAsset ?? rootBundle.loadString;

  static const levelsAsset = 'assets/levels/levels.json';
  static const worldsAsset = 'assets/data/worlds.json';

  final Future<String> Function(String path) _loadAsset;
  Future<Map<int, LevelDefinition>>? _levels;
  Future<List<World>>? _worlds;

  /// Bölüm verisi. Bilinmeyen numara → [RangeError].
  Future<LevelDefinition> getLevel(int number) async {
    final levels = await (_levels ??= _readLevels());
    final level = levels[number];
    if (level == null) {
      throw RangeError.range(number, 1, GameConfig.levelCount, 'level');
    }
    return level;
  }

  Future<List<World>> listWorlds() => _worlds ??= _readWorlds();

  /// Bölümün dünyası (1–50 → 1. dünya).
  Future<World> worldOf(int level) async {
    final worlds = await listWorlds();
    final number = (level - 1) ~/ GameConfig.levelsPerWorld + 1;
    return worlds.firstWhere((w) => w.number == number);
  }

  Future<Map<int, LevelDefinition>> _readLevels() async {
    final json = jsonDecode(await _loadAsset(levelsAsset));
    final list = (json as Map<String, dynamic>)['levels'] as List<dynamic>;
    return {
      for (final item in list)
        (item as Map<String, dynamic>)['number'] as int:
            LevelDefinition.fromJson(item),
    };
  }

  Future<List<World>> _readWorlds() async {
    final json = jsonDecode(await _loadAsset(worldsAsset));
    final list = (json as Map<String, dynamic>)['worlds'] as List<dynamic>;
    return [
      for (final item in list) World.fromJson(item as Map<String, dynamic>),
    ];
  }
}
