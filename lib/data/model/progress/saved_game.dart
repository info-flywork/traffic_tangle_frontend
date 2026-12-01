// f2f: alan modeli — tools/domain_models.py üretir; elle değiştirme (alan eklemek: add-field)
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:traffic_tangle/core/base/model/base_model.dart';

part 'saved_game.g.dart';

/// Yarım kalan bölüm (resume_board). board = motorun kendi toJson'u
/// (araç hücreleri, açık kapılar, çıkan araçlar, kalan süre);
/// bu model onu yorumlamaz.
@JsonSerializable()
class SavedGame extends Equatable implements BaseModel<SavedGame> {
  const SavedGame({
    required this.levelNumber,
    required this.board,
    required this.savedAt,
    this.movesUsed = 0,
    this.carsExited = 0,
  });

  factory SavedGame.fromJson(Map<String, dynamic> json) =>
      _$SavedGameFromJson(json);

  final int levelNumber;
  final int movesUsed;
  final int carsExited;
  final Map<String, dynamic> board;
  final DateTime savedAt;

  SavedGame copyWith({
    int? levelNumber,
    int? movesUsed,
    int? carsExited,
    Map<String, dynamic>? board,
    DateTime? savedAt,
  }) => SavedGame(
    levelNumber: levelNumber ?? this.levelNumber,
    movesUsed: movesUsed ?? this.movesUsed,
    carsExited: carsExited ?? this.carsExited,
    board: board ?? this.board,
    savedAt: savedAt ?? this.savedAt,
  );

  @override
  SavedGame fromJson(Map<String, dynamic> json) => SavedGame.fromJson(json);

  @override
  Map<String, dynamic> toJson() => _$SavedGameToJson(this);

  @override
  List<Object?> get props => [
    levelNumber,
    movesUsed,
    carsExited,
    board,
    savedAt,
  ];
}
