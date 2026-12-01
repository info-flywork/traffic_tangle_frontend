import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/generated/assets.gen.dart';

/// Bölümün dünyasına göre arka plan (her 50 bölümde bir değişir).
AssetGenImage worldBackground(int level) {
  final world =
      ((level.clamp(1, GameConfig.levelCount) - 1) ~/
          GameConfig.levelsPerWorld) +
      1;
  return switch (world) {
    2 => Assets.images.imgBgWorld2,
    3 => Assets.images.imgBgWorld3,
    4 => Assets.images.imgBgWorld4,
    _ => Assets.images.imgBgPuzzle,
  };
}
