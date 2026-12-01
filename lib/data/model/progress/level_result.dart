// f2f: alan modeli — tools/domain_models.py üretir; elle değiştirme (alan eklemek: add-field)
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:traffic_tangle/core/base/model/base_model.dart';
import 'package:traffic_tangle/data/model/progress/result_kind.dart';

part 'level_result.g.dart';

/// Bölüm bitince ProgressRepository.completeLevel'in döndürdüğü sonuç;
/// level_complete ekranına extra ile taşınır (AR-31).
@JsonSerializable()
class LevelResult extends Equatable implements BaseModel<LevelResult> {
  const LevelResult({
    required this.levelNumber,
    required this.movesUsed,
    required this.coinBalance,
    this.coinsEarned = 50,
    this.starsEarned = 0,
    this.worldBonus = 0,
    this.finaleBonus = 0,
    this.kind = ResultKind.level,
    this.nextWorldName,
    this.buildingReady = false,
  });

  factory LevelResult.fromJson(Map<String, dynamic> json) =>
      _$LevelResultFromJson(json);

  final int levelNumber;
  final int movesUsed;
  final int coinsEarned;

  /// ilk bitişte 1, tekrar oynamada 0
  final int starsEarned;

  /// 20. bölümde +500
  final int worldBonus;

  /// 200. bölümde +1000
  final int finaleBonus;
  final int coinBalance;
  final ResultKind kind;

  /// dünya bitince açılan dünyanın adı
  final String? nextWorldName;

  /// yıldız eşiği geçildi → şehirde Yenile vurgusu
  final bool buildingReady;

  LevelResult copyWith({
    int? levelNumber,
    int? movesUsed,
    int? coinsEarned,
    int? starsEarned,
    int? worldBonus,
    int? finaleBonus,
    int? coinBalance,
    ResultKind? kind,
    String? nextWorldName,
    bool? buildingReady,
  }) => LevelResult(
    levelNumber: levelNumber ?? this.levelNumber,
    movesUsed: movesUsed ?? this.movesUsed,
    coinsEarned: coinsEarned ?? this.coinsEarned,
    starsEarned: starsEarned ?? this.starsEarned,
    worldBonus: worldBonus ?? this.worldBonus,
    finaleBonus: finaleBonus ?? this.finaleBonus,
    coinBalance: coinBalance ?? this.coinBalance,
    kind: kind ?? this.kind,
    nextWorldName: nextWorldName ?? this.nextWorldName,
    buildingReady: buildingReady ?? this.buildingReady,
  );

  @override
  LevelResult fromJson(Map<String, dynamic> json) => LevelResult.fromJson(json);

  @override
  Map<String, dynamic> toJson() => _$LevelResultToJson(this);

  @override
  List<Object?> get props => [
    levelNumber,
    movesUsed,
    coinsEarned,
    starsEarned,
    worldBonus,
    finaleBonus,
    coinBalance,
    kind,
    nextWorldName,
    buildingReady,
  ];
}
