// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'level_result.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LevelResult _$LevelResultFromJson(Map<String, dynamic> json) => LevelResult(
  levelNumber: (json['level_number'] as num).toInt(),
  movesUsed: (json['moves_used'] as num).toInt(),
  coinBalance: (json['coin_balance'] as num).toInt(),
  coinsEarned: (json['coins_earned'] as num?)?.toInt() ?? 50,
  starsEarned: (json['stars_earned'] as num?)?.toInt() ?? 0,
  worldBonus: (json['world_bonus'] as num?)?.toInt() ?? 0,
  finaleBonus: (json['finale_bonus'] as num?)?.toInt() ?? 0,
  kind:
      $enumDecodeNullable(_$ResultKindEnumMap, json['kind']) ??
      ResultKind.level,
  nextWorldName: json['next_world_name'] as String?,
  buildingReady: json['building_ready'] as bool? ?? false,
);

Map<String, dynamic> _$LevelResultToJson(LevelResult instance) =>
    <String, dynamic>{
      'level_number': instance.levelNumber,
      'moves_used': instance.movesUsed,
      'coins_earned': instance.coinsEarned,
      'stars_earned': instance.starsEarned,
      'world_bonus': instance.worldBonus,
      'finale_bonus': instance.finaleBonus,
      'coin_balance': instance.coinBalance,
      'kind': _$ResultKindEnumMap[instance.kind]!,
      'next_world_name': instance.nextWorldName,
      'building_ready': instance.buildingReady,
    };

const _$ResultKindEnumMap = {
  ResultKind.level: 'level',
  ResultKind.world: 'world',
  ResultKind.finale: 'finale',
};
