// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'game_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GameSettings _$GameSettingsFromJson(Map<String, dynamic> json) => GameSettings(
  soundEffects: json['sound_effects'] as bool? ?? true,
  music: json['music'] as bool? ?? true,
  vibration: json['vibration'] as bool? ?? false,
);

Map<String, dynamic> _$GameSettingsToJson(GameSettings instance) =>
    <String, dynamic>{
      'sound_effects': instance.soundEffects,
      'music': instance.music,
      'vibration': instance.vibration,
    };
