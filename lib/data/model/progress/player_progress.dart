// f2f: alan modeli — tools/domain_models.py üretir; elle değiştirme (alan eklemek: add-field)
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:traffic_tangle/core/base/model/base_model.dart';

part 'player_progress.g.dart';

/// Oyuncunun kalıcı ilerlemesi (yerel kayıt, SharedPrefManager). Coin, yıldız, açılan / biten bölümler, güçlendirici stokları, tek seferlik bayraklar. Motor tahtası değil — tahta lib/domain/game'de.
@JsonSerializable()
class PlayerProgress extends Equatable implements BaseModel<PlayerProgress> {
  const PlayerProgress({
    this.coins = 300,
    this.stars = 0,
    this.completedLevels = const [],
    this.highestUnlockedLevel = 1,
    this.lastPlayedLevel = 1,
    this.freezeTimeCount = 2,
    this.magicWandCount = 1,
    this.colorBoxCount = 0,
    this.hintCount = 0,
    this.starterPackBought = false,
    this.tutorialSeen = false,
    this.finaleShown = false,
    this.renewedBuildingIds = const [],
    this.unlimitedUntil = 0,
    this.lives = 5,
    this.livesUpdatedAtMs = 0,
  });

  factory PlayerProgress.fromJson(Map<String, dynamic> json) =>
      _$PlayerProgressFromJson(json);

  /// başlangıç bakiyesi 300 (varsayım); üst bar CoinPill
  final int coins;

  /// her bölüm İLK bitişte +1; bina eşiği bununla karşılaştırılır, yenilemede harcanır
  final int stars;

  /// bitmiş bölüm numaraları (1–200)
  final List<int> completedLevels;

  /// sıradaki açık bölüm; kilitli = bundan büyük
  final int highestUnlockedLevel;

  /// city_home OYNA 'Bölüm N' ve section_select açılış dünyası
  final int lastPlayedLevel;

  /// Süreyi Dondur stoğu (rozet)
  final int freezeTimeCount;

  /// Sihirli Çubuk stoğu (rozet)
  final int magicWandCount;

  /// Renk Kutusu stoğu (mağazadan); 0 iken oyunda coin ile ödenir
  final int colorBoxCount;

  /// İpucu stoğu (mağazadan); 0 iken oyunda coin ile ödenir
  final int hintCount;

  /// Başlangıç Paketi tek seferlik; alındıysa mağazada gizlenir
  final bool starterPackBought;
  final bool tutorialSeen;

  /// final_200 bir kez gösterilir
  final bool finaleShown;
  final List<String> renewedBuildingIds;

  /// Can sayısı (en fazla 5); yenilenme [livesUpdatedAtMs]'den hesaplanır.
  final int lives;
  final int unlimitedUntil;

  /// Can yenilenme saatinin başladığı an (epoch ms); 0 = dolu.
  final int livesUpdatedAtMs;

  PlayerProgress copyWith({
    int? coins,
    int? stars,
    List<int>? completedLevels,
    int? highestUnlockedLevel,
    int? lastPlayedLevel,
    int? freezeTimeCount,
    int? magicWandCount,
    int? colorBoxCount,
    int? hintCount,
    bool? starterPackBought,
    bool? tutorialSeen,
    bool? finaleShown,
    List<String>? renewedBuildingIds,
    int? unlimitedUntil,
    int? lives,
    int? livesUpdatedAtMs,
  }) => PlayerProgress(
    coins: coins ?? this.coins,
    stars: stars ?? this.stars,
    completedLevels: completedLevels ?? this.completedLevels,
    highestUnlockedLevel: highestUnlockedLevel ?? this.highestUnlockedLevel,
    lastPlayedLevel: lastPlayedLevel ?? this.lastPlayedLevel,
    freezeTimeCount: freezeTimeCount ?? this.freezeTimeCount,
    magicWandCount: magicWandCount ?? this.magicWandCount,
    colorBoxCount: colorBoxCount ?? this.colorBoxCount,
    hintCount: hintCount ?? this.hintCount,
    starterPackBought: starterPackBought ?? this.starterPackBought,
    tutorialSeen: tutorialSeen ?? this.tutorialSeen,
    finaleShown: finaleShown ?? this.finaleShown,
    renewedBuildingIds: renewedBuildingIds ?? this.renewedBuildingIds,
    unlimitedUntil: unlimitedUntil ?? this.unlimitedUntil,
    lives: lives ?? this.lives,
    livesUpdatedAtMs: livesUpdatedAtMs ?? this.livesUpdatedAtMs,
  );

  @override
  PlayerProgress fromJson(Map<String, dynamic> json) =>
      PlayerProgress.fromJson(json);

  @override
  Map<String, dynamic> toJson() => _$PlayerProgressToJson(this);

  @override
  List<Object?> get props => [
    coins,
    stars,
    completedLevels,
    highestUnlockedLevel,
    lastPlayedLevel,
    freezeTimeCount,
    magicWandCount,
    colorBoxCount,
    hintCount,
    starterPackBought,
    tutorialSeen,
    finaleShown,
    renewedBuildingIds,
    lives,
    unlimitedUntil,
    livesUpdatedAtMs,
  ];
}
