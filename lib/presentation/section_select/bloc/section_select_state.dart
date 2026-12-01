import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/data/model/world/world.dart';

sealed class SectionSelectState extends Equatable {
  const SectionSelectState();

  @override
  List<Object?> get props => [];
}

final class SectionSelectLoading extends SectionSelectState {
  const SectionSelectLoading();
}

enum LevelTileStatus { completed, open, locked }

/// Karo dokunuşunun sonucu: oyunu aç ya da "kilitli" uyarısı göster.
enum SectionSelectNavKind { play, locked }

class SectionSelectNav extends Equatable {
  const SectionSelectNav(this.kind, this.level);

  final SectionSelectNavKind kind;
  final int level;

  @override
  List<Object?> get props => [kind, level];
}

final class SectionSelectLoaded extends SectionSelectState {
  const SectionSelectLoaded({
    required this.worlds,
    required this.completedLevels,
    required this.highestUnlockedLevel,
    required this.worldIndex,
    this.coins = 0,
    this.nav,
  });

  final List<World> worlds;
  final Set<int> completedLevels;
  final int highestUnlockedLevel;

  /// Görünen dünya (0 tabanlı); açılışta son oynanan bölümün dünyası.
  final int worldIndex;

  /// Coin bakiyesi (üst hap).
  final int coins;
  final SectionSelectNav? nav;

  /// Toplam bölüm sayısı.
  int get totalLevels => worlds.fold(0, (a, w) => a + w.levelCount);

  /// Oynanacak bölüm (açık en yüksek bölüm).
  int get currentLevel => highestUnlockedLevel.clamp(1, totalLevels);

  /// Bölümün dünyası.
  World worldOf(int level) => worlds.lastWhere(
    (w) => w.firstLevel <= level,
    orElse: () => worlds.first,
  );

  LevelTileStatus statusOf(int level) {
    if (completedLevels.contains(level)) return LevelTileStatus.completed;
    return level <= highestUnlockedLevel
        ? LevelTileStatus.open
        : LevelTileStatus.locked;
  }

  SectionSelectLoaded copyWith({int? worldIndex, SectionSelectNav? nav}) =>
      SectionSelectLoaded(
        worlds: worlds,
        completedLevels: completedLevels,
        highestUnlockedLevel: highestUnlockedLevel,
        worldIndex: worldIndex ?? this.worldIndex,
        coins: coins,
        nav: nav,
      );

  @override
  List<Object?> get props => [
    worlds,
    completedLevels,
    highestUnlockedLevel,
    worldIndex,
    coins,
    nav,
  ];
}

final class SectionSelectError extends SectionSelectState {
  const SectionSelectError();
}
