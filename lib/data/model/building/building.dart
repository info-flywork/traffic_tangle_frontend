// f2f: alan modeli — tools/domain_models.py üretir; elle değiştirme (alan eklemek: add-field)
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:traffic_tangle/core/base/model/base_model.dart';

part 'building.g.dart';

/// Kasabadaki yenilenebilir bina (kasaba başına 10). Eşik = toplam yıldız (1 yıldız = 1 bitmiş bölüm, tasarımdaki '10 bölüm' metniyle aynı sayı). Katalog: assets/data/buildings.json.
@JsonSerializable()
class Building extends Equatable implements BaseModel<Building> {
  const Building({
    required this.id,
    required this.name,
    required this.shortName,
    required this.worldNumber,
    required this.index,
    required this.requiredStars,
    required this.image,
    required this.renewedImage,
    this.totalInWorld = 10,
    this.renewReward = 200,
    this.isRenewed = false,
  });

  factory Building.fromJson(Map<String, dynamic> json) =>
      _$BuildingFromJson(json);

  final String id;

  /// Kasaba Kütüphanesi
  final String name;

  /// Kütüphane — 'Kütüphane yenilendi!', 'Sıradaki bina: Fırın'
  final String shortName;
  final int worldNumber;

  /// Bina 3/10
  final int index;
  final int totalInWorld;
  final int requiredStars;

  /// asset adı; yalnızca kütüphane görseli var, diğerleri onu kullanır
  final String image;
  final String renewedImage;
  final int renewReward;
  final bool isRenewed;

  Building copyWith({
    String? id,
    String? name,
    String? shortName,
    int? worldNumber,
    int? index,
    int? totalInWorld,
    int? requiredStars,
    String? image,
    String? renewedImage,
    int? renewReward,
    bool? isRenewed,
  }) => Building(
    id: id ?? this.id,
    name: name ?? this.name,
    shortName: shortName ?? this.shortName,
    worldNumber: worldNumber ?? this.worldNumber,
    index: index ?? this.index,
    totalInWorld: totalInWorld ?? this.totalInWorld,
    requiredStars: requiredStars ?? this.requiredStars,
    image: image ?? this.image,
    renewedImage: renewedImage ?? this.renewedImage,
    renewReward: renewReward ?? this.renewReward,
    isRenewed: isRenewed ?? this.isRenewed,
  );

  @override
  Building fromJson(Map<String, dynamic> json) => Building.fromJson(json);

  @override
  Map<String, dynamic> toJson() => _$BuildingToJson(this);

  @override
  List<Object?> get props => [
    id,
    name,
    shortName,
    worldNumber,
    index,
    totalInWorld,
    requiredStars,
    image,
    renewedImage,
    renewReward,
    isRenewed,
  ];
}
