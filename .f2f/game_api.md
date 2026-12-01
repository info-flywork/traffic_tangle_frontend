# Traffic Tangle — oyun motoru API'si (ekran agent'ları için)

Tür: **sıra tabanlı** (woodbloom kalıbı). Her sürükleme bir BLoC olayı; motor oturumu (`GameSession`) BLoC'ta,
state = motorun değişmez `GameSnapshot`'ı. Tahta **widget'larla** çizilir (CustomPainter yok). Tek gerçek zamanlı
parça bölümün geri sayımı: `LevelClockController` (Ticker) — HUD'a `ValueNotifier` ile gider.

## Dosyalar

| Ne | Yer |
|---|---|
| Ayar sabitleri (fiyat, ödül, süre, zorluk eğrisi) | `lib/domain/game/game_config.dart` → `GameConfig.*` |
| Bölüm verisi | `lib/domain/game/level.dart` → `LevelDefinition`, `CarSpec`, `Gate`, `GateLock`, `CarColor`, `CarAxis`, `GateSide`, `LevelFeature` |
| Oturum (kurallar) | `lib/domain/game/game_session.dart` → `GameSession`, `SlideMove`, `MoveOutcome` |
| Olaylar (sealed) | `lib/domain/game/game_events.dart` |
| Snapshot | `lib/domain/game/game_snapshot.dart` → `GameSnapshot`, `CarView`, `GateView`, `GameHint`, `SessionStatus`, `HintDirection` |
| Sürükleme sınırı | `lib/domain/game/board.dart` → `SlideLimit`, `GateStatus` |
| Figma örnek bölümleri | `lib/domain/game/level_generator.dart` → `HandmadeLevels.b01 / b07 / b09` |
| Geri sayım (Ticker) | `lib/core/game/level_clock_controller.dart` |
| Tahta ölçüsü / sürükleme → hücre | `lib/core/game/board_geometry.dart` |
| Olay → ses + titreşim | `lib/core/game/game_feedback.dart` (`GameFeedback`, DI) |
| Ses / titreşim | `lib/core/sound/sound_manager.dart` (`GameSound`), `lib/core/haptics/haptic_manager.dart` |
| Repository'ler (`_game`) | `lib/data/repository/progress_repository.dart`, `lib/data/repository/level_repository.dart` |
| Katalog | `assets/levels/levels.json` (200 bölüm, `dart run tool/generate_levels.dart`), `assets/data/worlds.json` |

DI (`.f2f/manifests/_game.json`, hepsi lazySingleton): `SoundManager`, `HapticManager`, `GameFeedback`,
`LevelRepository`, `ProgressRepository`. View'da getIt yok (AR-08): game BLoC bunları kurucuda alır, view
`bloc.feedback` / `bloc.session` ile erişir.

## Kurallar (özet — ayrıntı GameConfig ve kod yorumlarında)

- Araç kendi ekseninde kayar; **her yeni hücre 1 hamle**, kapıdan çıkış +1 hamle. Sarı = otobüs (3 hücre,
  `img_car_yellow_3`), diğerleri 2 hücre.
- Kapı kenarda bir satır / sütunda. Araç ancak **hattının ucundaki kendi rengindeki açık kapıdan** çıkar.
- Yanlış renk → `WrongGate`; kilitli → `GateLockedHit`: araç yerinde kalır, hamle düşmez (bant 2 sn:
  `GameConfig.noticeSeconds`).
- Kilit: `gate.lock = GateLock(color, count)` → o renkten `count` araç çıkınca `GateOpened` (açık kalır).
- Donmuş araç (`CarView.isFrozen`, `thawIn`): kıpırdamaz, **rengini gizle** (`img_car_frozen_2`); her çıkışta
  `thawIn` 1 azalır, 0'da `CarThawed`.
- Süre her bölümde (`level.timeLimitSeconds`), hamle sınırı bazı bölümlerde (`level.moveLimit`, null = yok).
- Kalan hamle ≤ 3 → bir kez `LowMoves`; 0 ve araç kaldı → `OutOfMoves` (status `outOfMoves`). Süre 0 → `TimeUp`
  (status `outOfTime`). Bütün araçlar çıkınca `LevelCleared(movesUsed)`.

## Oturumu kurmak (BLoC)

```dart
// deps: LevelRepository, ProgressRepository, GameFeedback (+ SettingsRepository)
final level = await _levels.getLevel(levelNumber);        // anında (bellekte)
session = GameSession(level);                              // yeni / sıfırla / "Baştan başla"
session = GameSession.fromJson(level, saved.board);        // "Devam et" (SavedGame)
emit(state.copyWith(phase: GamePhase.intro, snapshot: session.snapshot));
```

Öğretici (B01, `level.features.contains(LevelFeature.tutorial)`): adım = en küçük kimlikli kalan araç
(kırmızı → mavi → sarı, "Adım 1/3"): `session.restrictTo(car)`; el işaretçisi için `session.findHint()` (o adımın
aracı ve kapısı). Bitince `progress.markTutorialSeen()`. "Öğreticiyi atla" (D-005) aynı çağrı + şehre git.

## Girdi (her biri bir BLoC olayı)

| Eylem | Çağrı | Not |
|---|---|---|
| Sürükle bırak | `session.play(SlideMove(car, cells))` | `cells` işaretli (+ sağ / aşağı). Kapıya kadar boş yolun ötesi = çıkış denemesi |
| Sürüklerken sınır | `session.limitOf(car, -1 / +1)` → `SlideLimit(free, gate, status)` | `BoardGeometry.clampDrag(px, back, forward)` kapıya 1 hücre fazlasına izin verir |
| Sürüklenebilir mi | `session.canDrag(car)` | donmuş / öğretici kilidi / oyun dışı → false |
| Süreyi Dondur | `progress.useBooster(BoosterType.freezeTime)` → true ise `session.freezeTime()`, `clock.sync()` | 10 sn; `clock.frozen` true |
| Sihirli Çubuk | `progress.useBooster(BoosterType.magicWand)` → seçim modu → dokunulan araç: `session.useMagicWand(car)` | donmuş dahil |
| Renk Kutusu | renk seçici (game_board karesi) → `session.colorBoxTargets(color)` boşsa coin düşme; değilse `progress.spendCoins(GameConfig.colorBoxPrice, BoosterType.colorBox)` → `session.useColorBox(color)` | false → hintNoCoin kartı (fiyat 150) |
| İpucu | `final hint = session.findHint()` → null: **hintNone** (coin düşmez). Fiyat `level.number <= GameConfig.freeHintUntilLevel ? 0 : GameConfig.hintPrice`; `spendCoins` false → **hintNoCoin**; true → `session.showHint(hint)` + `feedback.onHint()` | vurgu `snapshot.hint` — bir sonraki hamlede kendiliğinden silinir |
| +15 saniye | `spendCoins(GameConfig.extraTimePrice, BoosterType.extraTime)` → `session.addTime()`, `clock.sync()`, `clock.start()` | outOfTime kartı |
| +5 hamle (D-002) | `spendCoins(GameConfig.extraMovesPrice, BoosterType.extraTime)` → `session.addMoves()` | hamle varyantı |

Her çağrıdan sonra: `feedback.onEvents(outcome.events)` → `emit(state.copyWith(snapshot: session.snapshot, …))`.
Olaylara göre aşama / bant:

```dart
for (final e in outcome.events) {
  switch (e) {
    case WrongGate(:final carColor):       // bant "Yanlış kapı" — renk adı: LocaleKeys.game_engine_color_*
    case GateLockedHit(:final gate, :final progress): // "Kapı kilitli" — gate.lock!.color / count
    case GateOpened(:final gate):          // "Kapı açıldı"
    case LowMoves():                       // "Son 3 hamle"
    case LevelCleared(:final movesUsed):   // clock.stop(); progress.completeLevel(n, movesUsed: …) → context.go(level_complete, extra: result)
    case OutOfMoves():                     // clock.stop(); phase outOfTime (hamle metni)
    default:
  }
}
```

İpucu metni: `"İpucu: ${color} aracı ${dir} kaydır"` → `LocaleKeys.game_engine_color_red` …,
`LocaleKeys.game_engine_dir_left` … (`hint.color`, `hint.direction`). `hint.gate` vurgulanacak kapı, `hint.car`
vurgulanacak araç, `hint.cells` el işaretçisinin gideceği hücre sayısı.

## HUD'a giden değerler

| HUD | Kaynak |
|---|---|
| "Süre 01:24" | `ValueListenableBuilder(valueListenable: clock.secondsLeft)` → `mm:ss` |
| Süre çubuğu | `clock.fraction` (0–1) |
| Saat ikonu mavi parlar | `clock.frozen` |
| "Kalan araçlar ★ 0/1" | `snapshot.exitedByColor[c]` / `snapshot.totalByColor[c]` (yalnız bölümdeki renkler; tamamsa ✓) |
| "Bölüm 9 · 9 hamle kaldı" | `snapshot.movesLeft` (null → `snapshot.movesUsed` "K hamle yaptın") |
| Güçlendirici rozetleri / coin | `progress.watchProgress()` → `freezeTimeCount`, `magicWandCount`, `coins` |
| Resume kartı "9 hamle yaptın, 2 araç çıktı" | `SavedGame.movesUsed` / `carsExited` (= `session.movesUsed` / `session.carsExited`) |
| Süren bitti "2 araç kaldı" | `snapshot.carsLeft` |

Kare kare değişen tek değer süre; BLoC'a girmez (saniyede 60 state = takılma).

## Kontrolcü ve aşama geçişleri

View mixin'i (`TickerProviderStateMixin`):

```dart
late final LevelClockController clock = LevelClockController(
  vsync: this,
  onEvents: (events) => bloc.add(GameClockEvents(events)), // TimeUp → outOfTime, LowTime → ses
);
// BlocConsumer listener'ında yeni oturum geldiğinde:
clock.attach(bloc.session);   // durur, HUD değerlerini oturumdan alır
```

| Geçiş | Çağrı |
|---|---|
| intro → playing (ilk dokunuş bandı kapatır) | `clock.start()` |
| playing → paused / resetConfirm / hintNoCoin / hintNone / colorPicking kartı | `clock.pause()` |
| kart kapandı → playing | `clock.start()` |
| uygulama arka plana (`WidgetsBindingObserver`) | `clock.pause()` + `sound.onLifecycleChanged(foreground: false)` + **BLoC tahtayı kaydeder** (`progress.saveGame(SavedGame(levelNumber, movesUsed, carsExited, board: session.toJson(), savedAt: AppClock.now()))`) → paused aşaması |
| Şehre dön (paused / outOfTime) | `saveGame` (yalnızca outOfTime değilse) → `context.go(city)` |
| Sıfırla / Tekrar dene / Baştan başla | `clearSavedGame()` → yeni `GameSession(level)` → `clock.attach(...)` → intro |
| +15 sn / +5 hamle | `session.addTime()` / `addMoves()` → `clock.sync()` → `clock.start()` |
| `TimeUp` / `OutOfMoves` / `LevelCleared` | kontrolcü TimeUp'ta kendini durdurur; diğerlerinde `clock.stop()` |
| dispose | `clock.dispose()` |

`progress.setLastPlayedLevel(n)` bölüm açılınca çağrılır. Müzik: oyun ekranı açılınca `sound.startMusic()`
(ayar kapalıysa çalmaz). Ses ayarları: SettingsRepository'yi yazan agent / splash
`sound.bindSettings(settingsRepo.watchSettings())` ve `haptics.bindSettings(...)` çağırır (bu bağlantı yoksa
varsayılan: efekt açık, müzik açık, titreşim kapalı — `GameSettings`).

## Tahta çizimi (widget)

```dart
LayoutBuilder(builder: (context, c) {
  final geo = BoardGeometry.fit(rows: snap.rows, cols: snap.cols, width: c.maxWidth, gap: 4);
  return SizedBox.fromSize(size: geo.size, child: Stack(children: [
    // ızgara hücreleri (geo.cellOrigin)
    for (final car in snap.cars)
      Positioned.fromRect(rect: geo.carRect(car), child: CarSprite(car)), // Assets.images.imgCarRed2 …,
                                                                          // donmuş → imgCarFrozen2, dikey → RotatedBox
  ]));
});
// kapılar: snap.gates → GateView.gate.side/index, renk ikonları ic_gate_<renk>_<kenar>; isLocked → kilit ikonu
```

Sürükleme: `onPanUpdate` → `px = geo.clampDrag(px + delta.axis, session.limitOf(car,-1), session.limitOf(car,1))`;
`onPanEnd` → `bloc.add(GameCarDropped(car, geo.cellsFor(px)))`. 8×8'de hücre < 44 px olursa
`BoardGeometry.minCell` dokunma alanı için aracın kendisine (araç ≥ 2 hücre) dokunulur.

## Golden / akış testlerinde durağan kare

- Ticker **çalıştırma**: `clock.attach(session)` yeter; zaman gerekiyorsa `clock.debugAdvance(seconds)`.
  `pumpAndSettle` yerine `pump(duration)`.
- Figma kareleri: `GameSession(HandmadeLevels.b09)` (Bölüm 9, 01:24, kilitli yeşil kapı), `HandmadeLevels.b07`
  (hamle sınırı 12), `HandmadeLevels.b01` (öğretici). B12 / B50: `LevelRepository(loadAsset: (p) =>
  File(p).readAsString()).getLevel(12 | 50)`.
- Figma'daki birebir araç dizilimi gerekiyorsa `LevelDefinition.parse(board: [...], gates: [...])` ile fikstür
  kurulur (Figma karelerinde bazı araçların hattında kapı yok — oynanamaz ama çizilebilir).
- Aşama kartı için BLoC state'i mock: `GamePhase.paused` + `GameSession(HandmadeLevels.b09).snapshot`.
- İpucu karesi: `session.showHint(session.findHint()!)` → kırmızı ★ sola (Figma hint_highlight).

## Kısa view örneği

```dart
Stack(children: [
  const AppBackdrop(image: …imgBgGame),
  Column(children: [
    GameTopBar(level: state.snapshot.levelNumber, onPause: () => bloc.add(const GamePaused())),
    GameHud(clock: clock, snapshot: state.snapshot),           // ValueListenableBuilder'lar
    GameInfoBand(phase: state.phase, notice: state.notice),    // intro / uyarı / ipucu metni
    Expanded(child: GameBoard(snapshot: state.snapshot, session: bloc.session,
                              onDrop: (car, cells) => bloc.add(GameCarDropped(car, cells)))),
    BoosterBar(progress: state.progress, onFreeze: …, onWand: …, onColorBox: …, onHint: …),
  ]),
  if (state.phase == GamePhase.paused) PausedCard(…),          // kartlar Stack'te, rota değil
  if (state.phase == GamePhase.outOfTime) OutOfTimeCard(…),
]);
```

## Ekonomi (ProgressRepository)

`completeLevel(n, movesUsed:)` → `LevelResult` (+50 coin her bitiş; ilk bitişte +1 yıldız; 20, 40 … ilk bitişte
+500 ve güçlendiricilerden +1, `kind: world`, `nextWorldName`; 200 ilk bitişte +1000 `kind: finale`; sıradaki bölüm
açılır; yarım kayıt silinir). `buildingReady` hep false döner — yıldız eşiği CityRepository'de (level_complete
ekranı `watchNextBuilding` ile karar verir). `spendCoins` yetersizse false (düşüm yok); `useBooster` stok 0 → false.
