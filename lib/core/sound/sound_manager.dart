import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:traffic_tangle/data/model/settings/game_settings.dart';

/// Oyun ses efektleri (`assets/sounds/`, scripts/generate_sounds.py —
/// lisanssız sentez).
enum GameSound {
  tap('tap.wav'),
  carSlide('car_slide.wav'),
  carExit('car_exit.wav'),
  carBump('car_bump.wav'),
  wrongGate('wrong_gate.wav'),
  gateOpen('gate_open.wav'),
  freeze('freeze.wav'),
  wand('wand.wav'),
  colorBox('color_box.wav'),
  hint('hint.wav'),
  coin('coin.wav'),
  goldTick('gold_tick.wav'),
  goldFinish('gold_finish.wav'),
  lowTime('low_time.wav'),
  tick('tick.wav'),
  tock('tock.wav'),
  levelComplete('level_complete.wav'),
  fail('fail.wav');

  const GameSound(this.file);

  final String file;
}

/// Efektleri (havuzla, aynı anda birkaç ses) ve döngü müziği çalar; ayarlardaki
/// "Ses efektleri" / "Müzik" anahtarlarına uyar ([applySettings] /
/// [bindSettings]). iOS'ta sessiz moda saygı duyar, diğer uygulamaların
/// müziğini kesmez. Yükleme hatasında oyun sessiz devam eder.
class SoundManager {
  SoundManager();

  /// 6 kez dikişsiz tekrarlanan döngü. Dosya bir es'te başlar ve biter; es,
  /// iOS oynatıcısının başa sarma beklemesi (~135 ms) kadar kısaltıldı ki
  /// ritim kaymasın.
  static const _musicFile = 'music.m4a';

  /// Müzik efektlerin altında, arka planda kalır.
  static const _musicVolume = 0.14;

  final Map<GameSound, AudioPool> _pools = {};
  AudioPlayer? _music;
  Future<void>? _loading;
  StreamSubscription<GameSettings>? _settingsSub;
  GameSettings _settings = const GameSettings();
  bool _foreground = true;
  bool _musicWanted = false;
  bool _musicReady = false;

  bool get effectsEnabled => _settings.soundEffects;

  bool get musicEnabled => _settings.music;

  /// Splash'te bir kez çağrılır.
  Future<void> preload() => _loading ??= _load();

  /// Ayarlar değişti (SettingsRepository.watchSettings'ten).
  void applySettings(GameSettings settings) {
    _settings = settings;
    _syncMusic();
  }

  /// Canlı ayar akışına bağlanır (önceki bağlantı kapanır).
  void bindSettings(Stream<GameSettings> settings) {
    unawaited(_settingsSub?.cancel());
    _settingsSub = settings.listen(applySettings);
  }

  void play(GameSound sound, {double volume = 0.7}) {
    if (!_settings.soundEffects) return;
    final pool = _pools[sound];
    if (pool == null) return;
    unawaited(_quiet(pool.start(volume: volume)));
  }

  /// Döngü müziği ister (ayar kapalıysa yalnızca isteği hatırlar).
  void startMusic() {
    _musicWanted = true;
    _syncMusic();
  }

  void stopMusic() {
    _musicWanted = false;
    _syncMusic();
  }

  /// Uygulama arka plana gidince müzik susar, dönünce sürer.
  void onLifecycleChanged({required bool foreground}) {
    _foreground = foreground;
    _syncMusic();
  }

  Future<void> _load() async {
    try {
      await AudioPlayer.global.setAudioContext(
        // Sessiz modda da çalar (oyun sesi), diğer uygulamaların sesini kesmez.
        AudioContextConfig(
          focus: AudioContextConfigFocus.mixWithOthers,
        ).build(),
      );
    } on Object catch (e) {
      debugPrint('SoundManager: ses bağlamı ayarlanamadı: $e');
    }
    await Future.wait([
      for (final sound in GameSound.values) _loadEffect(sound),
      _loadMusic(),
    ]);
  }

  Future<void> _loadEffect(GameSound sound) async {
    try {
      _pools[sound] = await AudioPool.createFromAsset(
        path: 'sounds/${sound.file}',
        maxPlayers: 3,
      );
    } on Object catch (e) {
      debugPrint('SoundManager: ${sound.file} yüklenemedi: $e');
    }
  }

  Future<void> _loadMusic() async {
    try {
      final music = _music = AudioPlayer();
      await music.setReleaseMode(ReleaseMode.loop);
      await music.setVolume(_musicVolume);
      await music.setSource(AssetSource('sounds/$_musicFile'));
      _musicReady = true;
      _syncMusic();
    } on Object catch (e) {
      debugPrint('SoundManager: müzik yüklenemedi: $e');
    }
  }

  void _syncMusic() {
    final music = _music;
    if (!_musicReady || music == null) return;
    final shouldPlay = _musicWanted && _foreground && _settings.music;
    final future = shouldPlay ? music.resume() : music.pause();
    unawaited(_quiet(future));
  }

  /// Ses hatası oyunu durdurmaz (yalnızca günlüğe).
  static Future<void> _quiet(Future<Object?> future) async {
    try {
      await future;
    } on Object catch (e) {
      debugPrint('SoundManager: $e');
    }
  }
}
