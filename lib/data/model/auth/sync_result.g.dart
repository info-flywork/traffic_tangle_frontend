// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_result.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SyncResult _$SyncResultFromJson(Map<String, dynamic> json) => SyncResult(
  user: json['user'] == null
      ? null
      : SyncUser.fromJson(json['user'] as Map<String, dynamic>),
  created: json['created'] as bool?,
);

Map<String, dynamic> _$SyncResultToJson(SyncResult instance) =>
    <String, dynamic>{
      'user': instance.user?.toJson(),
      'created': instance.created,
    };

SyncUser _$SyncUserFromJson(Map<String, dynamic> json) =>
    SyncUser(id: json['id'] as String?, locale: json['locale'] as String?);

Map<String, dynamic> _$SyncUserToJson(SyncUser instance) => <String, dynamic>{
  'id': instance.id,
  'locale': instance.locale,
};
