// f2f: alan modeli — tools/domain_models.py üretir; elle değiştirme (alan eklemek: add-field)
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:traffic_tangle/core/base/model/base_model.dart';

part 'game_settings.g.dart';

/// Ses / müzik / titreşim anahtarları; SoundManager ve HapticManager uyar.
@JsonSerializable()
class GameSettings extends Equatable implements BaseModel<GameSettings> {
  const GameSettings({
    this.soundEffects = true,
    this.music = true,
    this.vibration = false,
  });

  factory GameSettings.fromJson(Map<String, dynamic> json) =>
      _$GameSettingsFromJson(json);

  final bool soundEffects;
  final bool music;
  final bool vibration;

  GameSettings copyWith({bool? soundEffects, bool? music, bool? vibration}) =>
      GameSettings(
        soundEffects: soundEffects ?? this.soundEffects,
        music: music ?? this.music,
        vibration: vibration ?? this.vibration,
      );

  @override
  GameSettings fromJson(Map<String, dynamic> json) =>
      GameSettings.fromJson(json);

  @override
  Map<String, dynamic> toJson() => _$GameSettingsToJson(this);

  @override
  List<Object?> get props => [soundEffects, music, vibration];
}
