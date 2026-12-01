// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'building.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Building _$BuildingFromJson(Map<String, dynamic> json) => Building(
  id: json['id'] as String,
  name: json['name'] as String,
  shortName: json['short_name'] as String,
  worldNumber: (json['world_number'] as num).toInt(),
  index: (json['index'] as num).toInt(),
  requiredStars: (json['required_stars'] as num).toInt(),
  image: json['image'] as String,
  renewedImage: json['renewed_image'] as String,
  totalInWorld: (json['total_in_world'] as num?)?.toInt() ?? 10,
  renewReward: (json['renew_reward'] as num?)?.toInt() ?? 200,
  isRenewed: json['is_renewed'] as bool? ?? false,
);

Map<String, dynamic> _$BuildingToJson(Building instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'short_name': instance.shortName,
  'world_number': instance.worldNumber,
  'index': instance.index,
  'total_in_world': instance.totalInWorld,
  'required_stars': instance.requiredStars,
  'image': instance.image,
  'renewed_image': instance.renewedImage,
  'renew_reward': instance.renewReward,
  'is_renewed': instance.isRenewed,
};
