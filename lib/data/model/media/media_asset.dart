import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:traffic_tangle/core/base/model/base_model.dart';

part 'media_asset.g.dart';

/// Yüklenen görsel (şablon — POST /media): CDN'de uygulamanın klasöründe
/// 1080 px (`url`) + 320 px (`thumbUrl`) WebP; `blurhash` yüklenirken renkli
/// bulanık önizleme. Listede / avatarda `thumbUrl`, detayda `url`.
@JsonSerializable()
class MediaAsset extends Equatable implements BaseModel<MediaAsset> {
  const MediaAsset({
    required this.id,
    required this.url,
    required this.thumbUrl,
    this.width = 0,
    this.height = 0,
    this.blurhash,
  });

  factory MediaAsset.fromJson(Map<String, dynamic> json) =>
      _$MediaAssetFromJson(json);

  final String id;
  final String url;
  final String thumbUrl;
  final int width;
  final int height;
  final String? blurhash;

  @override
  MediaAsset fromJson(Map<String, dynamic> json) => MediaAsset.fromJson(json);

  @override
  Map<String, dynamic> toJson() => _$MediaAssetToJson(this);

  @override
  List<Object?> get props => [id, url, thumbUrl, width, height, blurhash];
}
