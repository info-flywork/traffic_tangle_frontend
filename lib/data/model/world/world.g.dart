// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'world.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

World _$WorldFromJson(Map<String, dynamic> json) => World(
  number: (json['number'] as num).toInt(),
  name: json['name'] as String,
  firstLevel: (json['first_level'] as num).toInt(),
  levelCount: (json['level_count'] as num?)?.toInt() ?? 20,
);

Map<String, dynamic> _$WorldToJson(World instance) => <String, dynamic>{
  'number': instance.number,
  'name': instance.name,
  'first_level': instance.firstLevel,
  'level_count': instance.levelCount,
};
