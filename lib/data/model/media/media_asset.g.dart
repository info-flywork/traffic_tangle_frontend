// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'media_asset.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MediaAsset _$MediaAssetFromJson(Map<String, dynamic> json) => MediaAsset(
  id: json['id'] as String,
  url: json['url'] as String,
  thumbUrl: json['thumb_url'] as String,
  width: (json['width'] as num?)?.toInt() ?? 0,
  height: (json['height'] as num?)?.toInt() ?? 0,
  blurhash: json['blurhash'] as String?,
);

Map<String, dynamic> _$MediaAssetToJson(MediaAsset instance) =>
    <String, dynamic>{
      'id': instance.id,
      'url': instance.url,
      'thumb_url': instance.thumbUrl,
      'width': instance.width,
      'height': instance.height,
      'blurhash': instance.blurhash,
    };
