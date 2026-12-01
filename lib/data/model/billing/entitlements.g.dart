// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'entitlements.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Entitlements _$EntitlementsFromJson(Map<String, dynamic> json) => Entitlements(
  isPremium: json['is_premium'] as bool?,
  entitlements: (json['entitlements'] as List<dynamic>?)
      ?.map((e) => EntitlementItem.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$EntitlementsToJson(Entitlements instance) =>
    <String, dynamic>{
      'is_premium': instance.isPremium,
      'entitlements': instance.entitlements?.map((e) => e.toJson()).toList(),
    };

EntitlementItem _$EntitlementItemFromJson(Map<String, dynamic> json) =>
    EntitlementItem(
      id: json['id'] as String?,
      expiresAt: json['expires_at'] == null
          ? null
          : DateTime.parse(json['expires_at'] as String),
    );

Map<String, dynamic> _$EntitlementItemToJson(EntitlementItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'expires_at': instance.expiresAt?.toIso8601String(),
    };
