# Ortak API (Screen Builder'lar için)

Hepsi `package:traffic_tangle/core/...` altında. Metin prop olarak gelir; renk / yazı stili token'dır.

## Widget'lar (`lib/core/widgets/`)

| Sınıf | İmza | Not |
|---|---|---|
| `AppTitlePill` | `AppTitlePill(label:, onTap?)` | Yükseklik 44, hug. Başlık hapı. |
| `AppCounterPill` | `AppCounterPill(icon: AppCounterIcon.coin\|star, value: '120', style: cream\|glass, animateValue: false, animateFrom?: int, onTap?)` | `'+50'` ödül de buradan. `animateValue` + sayısal değer → sayarak değişir. `glass` = city_home yıldız/coin hapı (34 px ikon, gradyan, yarıçap 22). |
| `AppIconCircleButton` | `AppIconCircleButton(icon: Assets.icons.icDuraklat, onTap:, semanticLabel: LocaleKeys.x.tr(), size: 48)` | Dışa aktarılan SVG daireyi içerir (72×72, 12/8/12/16 pay); dişli için `size: 46`. |
| `AppGameButton` | `AppGameButton(label:, onPressed:, icon?, variant: green\|blue\|red\|cream\|disabled, size: large(68)\|medium(56), trailing?, autofocus)` | Genişlik fill. Etiket large `title24ExtraBold`, medium `title18ExtraBold` (IR). `onPressed: null` → %50 opak. `disabled` yalnız görünüm (onPressed verilebilir). |
| `AppCreamCard` | `AppCreamCard(child:, padding: all(26), width?, closeButton?)` | radius 24. `closeButton` sağ üst (−8, −12). |
| `AppCardHeader` | `AppCardHeader(title:, body?, badge?)` | Ortalı; yatay 40, gap 8. |
| `AppCardBadge` | `AppCardBadge(child: Assets.icons.icLock.svg(width: 48))` | 88 px daire, `colorYellow1005`. |
| `AppProgressBar` | `AppProgressBar(value: 0.8, height: 18, fillColor?, trackColor?, innerPadding?)` | Animasyonlu dolum. HUD süre çubuğu için `height: 8, fillColor: …` (iç boşluk 0). |
| `AppBackdrop` | `AppBackdrop(image: AppBackdropImage.city\|game\|celebrate\|cityHome, child:, dimmed: false, safeArea: true)` | `safeArea: true` → `SafeArea(bottom: false)`. Figma frame padding'i (54 / 34) zaten güvenli alanı içeriyorsa `safeArea: false` verip padding'i kendin yaz. |
| `AppRewardLayout` | `AppRewardLayout(pillLabel:, coinBalance:, previousCoinBalance?, image?, title:, body:, reward:, actions: [AppGameButton…], actionsEnabled: true)` | level_complete / building_renewed iskeleti; kendi `AppBackdrop(celebrate)`'ini içerir, üst boşluk `max(54, status bar)`, alt 34. |

Örnek:
```dart
AppBackdrop(
  image: AppBackdropImage.game,
  safeArea: false,
  child: Padding(
    padding: const EdgeInsets.fromLTRB(16, 54, 16, 34),
    child: Row(children: [
      AppIconCircleButton(icon: Assets.icons.icDuraklat, onTap: onPause,
          semanticLabel: LocaleKeys.game_pause.tr()),
      const Spacer(),
      AppTitlePill(label: LocaleKeys.game_level.tr(namedArgs: {'n': '$n'})),
      const Spacer(),
      AppCounterPill(icon: AppCounterIcon.coin, value: '$coins'),
    ]),
  ),
)
```

## Dialog'lar (`AppDialogs.instance`)

```dart
AppDialogs.instance.showLevelLocked(context,
    lockedLevel: 12, requiredLevel: 9, onPlay: () => context.push(...));
AppDialogs.instance.showStarsMissing(context,
    missing: 3, required: 10, current: 7, buildingShortName: 'Kütüphane',
    onPlay: () => context.push(RoutePaths.sectionSelect));
```
- Scrim `colorOrange900A75`. `showLevelLocked` scrim dokunuşuyla kapanır; `showStarsMissing` kapanmaz.
- Butonlar önce dialog'u kapatır, sonra `onPlay`'i çağırır. "Tamam" / "Vazgeç" / X yalnız kapatır.
- Metin anahtarları `LocaleKeys.dialogs_*` ve `LocaleKeys.common_close` (`_shared` manifest'i). Türkçe ek ("9’u") `trAccusative(int)` (`core/utils/tr_suffix.dart`) ile `{required_acc}` argümanından gelir.
- `DialogHandler.showNormalDialog` artık isteğe bağlı `barrierColor` alır (varsayılan değişmedi).

## Yok
Plan'da `bottomSheets` yok; `_shared` sahipli repository yok (ProgressRepository / LevelRepository `_game`, CityRepository `building_next`, SettingsRepository `settings` sahipli).
