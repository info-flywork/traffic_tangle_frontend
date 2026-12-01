// f2f: alan modeli — tools/domain_models.py üretir; elle değiştirme (alan eklemek: add-field)
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:traffic_tangle/core/base/model/base_model.dart';

part 'world.g.dart';

/// Dünya / kasaba (10 adet, her biri 20 bölüm). Katalog: assets/data/worlds.json.
@JsonSerializable()
class World extends Equatable implements BaseModel<World> {
  const World({
    required this.number,
    required this.name,
    required this.firstLevel,
    this.levelCount = 20,
  });

  factory World.fromJson(Map<String, dynamic> json) => _$WorldFromJson(json);

  final int number;

  /// Güneşli Kasaba, Liman Kasabası …
  final String name;
  final int firstLevel;
  final int levelCount;

  World copyWith({
    int? number,
    String? name,
    int? firstLevel,
    int? levelCount,
  }) => World(
    number: number ?? this.number,
    name: name ?? this.name,
    firstLevel: firstLevel ?? this.firstLevel,
    levelCount: levelCount ?? this.levelCount,
  );

  @override
  World fromJson(Map<String, dynamic> json) => World.fromJson(json);

  @override
  Map<String, dynamic> toJson() => _$WorldToJson(this);

  @override
  List<Object?> get props => [number, name, firstLevel, levelCount];
}
