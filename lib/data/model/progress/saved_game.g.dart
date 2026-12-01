// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saved_game.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SavedGame _$SavedGameFromJson(Map<String, dynamic> json) => SavedGame(
  levelNumber: (json['level_number'] as num).toInt(),
  board: json['board'] as Map<String, dynamic>,
  savedAt: DateTime.parse(json['saved_at'] as String),
  movesUsed: (json['moves_used'] as num?)?.toInt() ?? 0,
  carsExited: (json['cars_exited'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$SavedGameToJson(SavedGame instance) => <String, dynamic>{
  'level_number': instance.levelNumber,
  'moves_used': instance.movesUsed,
  'cars_exited': instance.carsExited,
  'board': instance.board,
  'saved_at': instance.savedAt.toIso8601String(),
};
