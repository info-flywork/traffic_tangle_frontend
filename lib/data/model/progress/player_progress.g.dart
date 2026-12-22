// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'player_progress.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PlayerProgress _$PlayerProgressFromJson(Map<String, dynamic> json) =>
    PlayerProgress(
      coins: (json['coins'] as num?)?.toInt() ?? 300,
      stars: (json['stars'] as num?)?.toInt() ?? 0,
      completedLevels:
          (json['completed_levels'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [],
      highestUnlockedLevel:
          (json['highest_unlocked_level'] as num?)?.toInt() ?? 1,
      lastPlayedLevel: (json['last_played_level'] as num?)?.toInt() ?? 1,
      freezeTimeCount: (json['freeze_time_count'] as num?)?.toInt() ?? 2,
      magicWandCount: (json['magic_wand_count'] as num?)?.toInt() ?? 1,
      colorBoxCount: (json['color_box_count'] as num?)?.toInt() ?? 0,
      hintCount: (json['hint_count'] as num?)?.toInt() ?? 0,
      starterPackBought: json['starter_pack_bought'] as bool? ?? false,
      tutorialSeen: json['tutorial_seen'] as bool? ?? false,
      finaleShown: json['finale_shown'] as bool? ?? false,
      renewedBuildingIds:
          (json['renewed_building_ids'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      unlimitedUntil: (json['unlimited_until'] as num?)?.toInt() ?? 0,
      lives: (json['lives'] as num?)?.toInt() ?? 5,
      livesUpdatedAtMs: (json['lives_updated_at_ms'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$PlayerProgressToJson(PlayerProgress instance) =>
    <String, dynamic>{
      'coins': instance.coins,
      'stars': instance.stars,
      'completed_levels': instance.completedLevels,
      'highest_unlocked_level': instance.highestUnlockedLevel,
      'last_played_level': instance.lastPlayedLevel,
      'freeze_time_count': instance.freezeTimeCount,
      'magic_wand_count': instance.magicWandCount,
      'color_box_count': instance.colorBoxCount,
      'hint_count': instance.hintCount,
      'starter_pack_bought': instance.starterPackBought,
      'tutorial_seen': instance.tutorialSeen,
      'finale_shown': instance.finaleShown,
      'renewed_building_ids': instance.renewedBuildingIds,
      'unlimited_until': instance.unlimitedUntil,
      'lives': instance.lives,
      'lives_updated_at_ms': instance.livesUpdatedAtMs,
    };
