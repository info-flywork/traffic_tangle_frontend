# Traffic Tangle — Uygulama Planı

Traffic Tangle sıra tabanlı bir trafik bulmacası. Oyuncu araçları kendi ekseninde kaydırır, her aracı kendi rengindeki
kenar kapısından çıkarır. 10 kasaba var, her birinde 20 bölüm (toplam 200). Kazanılan yıldızlarla kasabadaki binalar
yenilenir. Uygulama yalnızca iOS ve Android içindir, yalnızca dikey çalışır ve tamamen yereldir (backend yok, kayıt
SharedPrefManager'da).

## Figma kareleri → ekran / dialog / route

| Figma karesi | Karşılığı | Route |
|---|---|---|
| 01-01-splash (typewriter) | `splash` ekranı (ilk açılan) | `/splash` |
| city-home | `city_home` ekranı (diskte önbellekli) | `/city` |
| building-next | `building_next` ekranı | `/building-next` |
| stars-missing | `AppDialogs.showStarsMissing`, building_next üstünde | — |
| building-renewed | `building_renewed` ekranı | `/building-renewed` |
| section-select | `section_select` ekranı | `/levels` |
| section-locked | `AppDialogs.showLevelLocked`, section_select üstünde | — |
| settings | `settings` ekranı | `/settings` |
| tutorial | `game` ekranı, **tutorial** aşaması | `/game` |
| level-intro | `game`, **intro** aşaması | `/game` |
| game-board, puzzle-alt, puzzle-50, frozen-blockers | `game`, **playing** aşaması (game-board'da renk kutusu seçimi açık) | `/game` |
| wrong-color, door-locked, gate-opened, low-moves, hint-highlight | `game`, **notice** aşaması (bilgi bandındaki geçici uyarılar) | `/game` |
| paused | `game`, **paused** aşaması | `/game` |
| reset-confirm | `game`, **resetConfirm** aşaması | `/game` |
| hint-no-coin | `game`, **hintNoCoin** aşaması | `/game` |
| hint-none | `game`, **hintNone** aşaması | `/game` |
| resume-board | `game`, **resumeOffer** aşaması | `/game` |
| out-of-moves | `game`, **outOfTime** aşaması | `/game` |
| level-complete, world-complete, final-200 | `level_complete` ekranı (aynı düzen, 3 tür: bölüm / dünya / final) | `/level-complete` |

Oyun ekranının 17 karesi tek bir ekranın aşamalarıdır. Hiçbiri rota ya da `showDialog` değildir; hepsi ekranın
Stack'indeki kartlardır.

## Paylaşılan bileşenler (`lib/core/widgets`)

- **AppTitlePill**: 44 px krem başlık hapı ("Bölüm 9", "Ayarlar", "Sıradaki bina")
- **AppCounterPill**: coin / yıldız / "+50" hapı. İki stili var: krem ve cam (city_home). Değer değişince sayarak ilerler.
- **AppIconCircleButton**: 48 px geri / duraklat / dişli / kapat butonu
- **AppGameButton**: kalın tabanlı 3B buton. Varyantlar: yeşil / mavi / kırmızı / krem / gri. Boylar: 68 ve 56.
  Mevcut AppButton bu tasarıma uymadığı için yeni bir bileşen yazılıyor.
- **AppCreamCard** + **AppCardHeader**: modal ve sonuç kartı (radius 24, 2 px kenarlık, 88 px rozet)
- **AppProgressBar**: bina ilerlemesi ve oyun içi süre çubuğu
- **AppBackdrop**: tam ekran arka plan görseli (şehir / oyun / kutlama), isteğe bağlı karartma
- **AppRewardLayout**: kutlama ekranlarının iskeleti (level_complete ve building_renewed)

Dialoglar: `showLevelLocked(lockedLevel, requiredLevel, onPlay)`,
`showStarsMissing(missing, required, current, buildingShortName, onPlay)`.

## Navigasyon akışı

- Splash →
  - ilk açılışsa öğretici (game, B01)
  - yarım kalmış bölüm varsa kayıtlı tahta (game, resumeOffer)
  - diğer durumlarda Şehir
- Şehir →
  - OYNA ile sıradaki bölüm (game, intro)
  - dişli ile Ayarlar
  - yıldız pili ile Sıradaki bina *(karar #3)*
- Sıradaki bina →
  - Yenile, yıldız yeterliyse: Bina yenilendi → Devam et → Şehir
  - Yenile, yıldız yetersizse: Yıldız eksik dialogu → Bölüm oyna → Bölüm seç
  - Bölüm oyna → Bölüm seç
- Bölüm seç →
  - açık karo → game (intro)
  - kilitli karo → Kilitli bölüm dialogu → Bölüm N'u oyna → game
  - Geri → Şehir
- Game (oyun) →
  - bütün araçlar çıkınca → Bölüm tamamlandı (20. bölümde Dünya tamamlandı, 200. bölümde Final)
  - duraklatma kartından:
    - Ayarlar → Ayarlar
    - Şehre dön → Şehir (tahta kaydedilir)
    - Bölümü sıfırla → onay kartı
  - süre bitince → Süren bitti kartı:
    - Tekrar dene
    - +15 sn
    - Şehre dön
  - intro aşamasında Android geri → Bölüm seç
- Bölüm tamamlandı →
  - Sonraki bölüm / Sonraki dünya → game
  - Şehre dön → Şehir
  - Finalde "Bölümleri tekrar oyna" → Bölüm seç
- Ayarlar → Geri ile açıldığı yere döner (Şehir ya da oyun). Oyun yığında kaldığı için bölüm durumu korunur.

## Oyun (plan.json → game)

- **Tür:** Sıra tabanlı, woodbloom kalıbı. Her sürükleme bir BLoC olayıdır. Yalnızca süre sayacı kontrolcünün
  Ticker'ındadır.
- **Kurallar:**
  - Bir araç yeni bir hücreye oturunca 1 hamle sayılır.
  - Yanlış renkteki kapıya giden araç geri döner, hamle sayılmaz.
  - Kilitli kapı, koşulu sağlanınca açılır.
  - Donmuş araç, belirli sayıda araç çıkınca çözülür.
- **Güçlendiriciler:**
  - Süreyi Dondur: süreyi 10 sn durdurur (stok 2)
  - Sihirli Çubuk: seçilen aracı tahtadan çıkarır (stok 1)
  - Renk Kutusu: seçilen renkteki bütün araçları çıkarır (150 coin)
  - İpucu: çözücüyle bulunur (100 coin, B01–B03'te ücretsiz)
- **Ekonomi:**
  - Başlangıç bakiyesi 300 coin
  - Kazanç: bölüm +50, dünya +500, final +1000, bina yenileme +200
  - Yıldız: ilk bitişte +1. Bina eşiği olarak kullanılır, harcanmaz.
- **Repository'ler:**
  - `ProgressRepository` ve `LevelRepository`: sahibi f2f-game-engine (`_game`)
  - `CityRepository`: sahibi building_next
  - `SettingsRepository`: sahibi settings
- **Alan modeli** (`.f2f/domain.json`): PlayerProgress, World, Building, LevelResult, SavedGame, GameSettings. Enum'lar:
  ResultKind, BoosterType. Tahta ve araç tipleri motorun kendi tipleridir (`lib/domain/game`).

## Tema, cihaz, yön

- **Tema:** Karanlık tema karesi yok, uygulama yalnızca açık temada (`ThemeMode.light`) çalışır.
- **Tablet:** İçerik `AppResponsiveBody` ile ortalanır (telefon düzeni, 430 genişlik).
- **Yön:** Yalnızca dikey. Tasarımda yatay kare yok.
- **Sayfa geçişleri:** Prototip olmadığı için platform varsayılanı kullanılır.

## Varsayımlar (özet)

- **Yıldız ve bölüm sayısı:** 1 yıldız, ilk kez bitirilen 1 bölüme eşittir. Bu yüzden tasarımdaki "10 bölüm" metni,
  dev nottaki yıldız eşiğiyle aynı sayıdır.
- **Bina görselleri:** Yalnızca Kütüphane'nin görseli var. Diğer binalar da şimdilik bu görseli kullanır.
- **Bölüm başlangıcı (intro):** Figma'da Başla butonu yok. Bilgi bandı ilk dokunuşta kapanır ve süre başlar.
- **Hedef çipleri:** Figma'daki hedef çipi sayıları tahtayla tutarsız. Golden testler Figma değerlerini mock veriyle
  gösterir.
- **Tekrarlanan öğe sayıları:**
  - game_board: 36 hücre, 7 araç
  - puzzle_50: 8×8, 18 araç
  - section_select: 20 karo
- **Güçlendirici stoğu:** Stok 0 olunca kart pasifleşir. Satın alma yok. Her dünya bitince stoklara +1 eklenir.
- **Gizlilik ve destek:** Dış bağlantı olarak açılır.

## Konseye giden kararlar

1. **Metin dili** (etkisi yüksek): Figma metinleri Türkçe, spec yalnızca "en" diyor.
   - Önerim: varsayılan dil tr (Figma birebir) + en çevirisi.
   - Güven: 0.55
2. **Başarısızlık ölçütü** (etkisi yüksek): HUD süreyi gösteriyor, dev notlar hamle diyor.
   - Önerim: süre her bölümde var, hamle sınırı bazı bölümlerde ek olarak var.
   - Güven: 0.55
3. **Şehirden Bölüm seç ve Sıradaki bina'ya geçiş** (etkisi yüksek): Tasarımda buton yok.
   - Önerim: yıldız pili Sıradaki bina'yı açar, Sıradaki bina'daki "Bölüm oyna" Bölüm seç'i açar, OYNA sıradaki
     bölümü başlatır.
   - Güven: 0.6
4. **Mağaza yok** (etkisi yüksek):
   - Önerim: coin yetersizse "Yetersiz coin" kartı gösterilir, mağaza eklenmez.
   - Güven: 0.75
5. **Öğreticiyi atla** (etkisi düşük): Tasarımda buton var, dev not "atla yok" diyor.
   - Önerim: buton gösterilir ve çalışır.
   - Güven: 0.6
6. **section_locked karesinin arka planı** (etkisi düşük): section_select'ten farklı bir yerleşim.
   - Önerim: tek yerleşim (section_select) kullanılır. Bu karenin golden testinde arka plan farkı kabul edilir.
   - Güven: 0.75
