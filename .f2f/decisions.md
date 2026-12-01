# Kararlar

Agent'ların kullanıcıya sormadan verdiği kararlar (Karar Konseyi). Her biri geri alınabilir.

## D-001 · Uygulama metinlerinin dili: Figma metinleri Türkçe, spec yalnızca 'en' diyor

- **Karar:** tr (varsayılan, Figma birebir — golden tr ile) + en (çeviri); cihaz dili İngilizce ise en. Ayarlar 'Dil' satırı iki dil arasında seçici açar
- **Gerekçe:** Bütün Figma ekranlarındaki metinler Türkçe ve ayarlar ekranında 'Dil: Türkçe' seçicisi var. spec.locales=['en'] değeri kullanıcı prompt'undan değil, başarısız dil algılamasından (skor 0.0) geliyor. flutter-game kuralı da 'tasarım dili + en' diyor. tr varsayılan dil olarak Figma'yla birebir eşleşiyor, en ikinci dil oluyor, ayarlardaki Dil satırı da çalışıyor (AR-26).
- **Nasıl verildi:** konsey · 1 tur · $0.28
  - f2f-product-critic (tur 1): support → b — Figma metinleri Türkçe ('Bölüm seç', 'Duraklatıldı', 'Şehre dön'); ayarlar ekranında 'Dil: Türkçe' satırı var (D-001 bağlamı). spec.json locales yalnızca 'en' diyor ve design_locale skoru 0.0. flutter-game skill kuralı 'diller = tasarımın dili + en' diyor.
- **Değiştirmek için:** .f2f/spec.json locales (['tr','en'] olarak güncellenmeli); lib/l10n (veya assets/translations) tr/en dosyaları; varsayılan dil ve cihaz diline göre seçim app init / localization ayarında; ayarlar ekranındaki Dil seçicisi lib/presentation/settings.

## D-002 · Başarısızlık ölçütü: süre mi hamle mi? (HUD süre gösteriyor, dev notlar hamle diyor)

- **Karar:** İkisi birden: her bölümde süre sınırı (HUD, Süren bitti, +15 sn); bazı bölümlerde ek hamle sınırı (intro'da gösterilir, kalan 3'te uyarı, 0'da aynı kartın hamle metni + '+5 hamle 100')
- **Gerekçe:** Figma'da süre sınırı her karede görünüyor (HUD 'Süre', 'Süreyi Dondur', out_of_moves'ta 'Süren bitti' ve '+15 saniye satın al'). Hamle de görünen metinlerde var ('Bölüm 9 · 9 hamle kaldı', 'Son 3 hamle', 'Hamle sınırı: 12', '9 hamlede bitirdin'). level_intro dev notu hamle sınırını 'varsa' diyerek isteğe bağlı tanımlıyor. İkisini birden koruyan tek seçenek c; prompt (description) boş olduğu için Figma belirleyici. HUD'a hamle sayacı eklenmez (Figma'da yok): hamle intro, paused ve low_moves'ta gösterilir. Hamle bittiğinde aynı out_of_moves kartının metin varyantı ('Hamle bitti') kullanılır.
- **Nasıl verildi:** konsey · 1 tur · $0.35
  - f2f-product-critic (tur 1): support → c — Figma metinleri iki sınırı da içeriyor: paused.json'da 'Bölüm 9 · 9 hamle kaldı' (hamle sayacı) ve out_of_moves.json'da 'Süren bitti' + '+15 saniye satın al 100' (süre sınırı). game_board.json ve low_moves.json'daki 'Son 3 hamle' ve level_intro.json'daki 'Hamle sınırı: 12' ise dev notlarından geliyor. Seçenek a 'Bölüm 9 · 9 hamle kaldı' metnini, seçenek b ise 'Süren bitti' metnini ve HUD süresini bozar. Yalnız c, Figma'daki bütün kopyayı korur.
  - f2f-design-critic (tur 1): support → c — ref/out_of_moves.png: başlık 'Süren bitti', gövde 'Bölüm 9'da süren bitti, 2 araç kaldı', buton '+15 saniye satın al 100'. ir/screens/out_of_moves.json'da ayrıca 'Hamle bitti' metni ve 'altın harcayarak ek süre/hamle satın alınır' notu var. paused.json: 'Bölüm 9 · 9 hamle kaldı'. low_moves.json: 'Son 3 hamle'. level_intro.json: 'Hamle sınırı: 12' ve 'varsa hamle sınırı'. game_board.json: 'Figma'da hamle sayacı yok, Süre paneli (01:24) var'.
- **Değiştirmek için:** .f2f/plan.json game bölümündeki bölüm verisi (timeLimit / moveLimit), lib/domain/game oyun motorundaki kaybetme koşulu ve out_of_moves kartının süre/hamle metin varyantı

## D-003 · Şehir ana sayfasından Bölüm seç ve Sıradaki bina'ya nasıl gidilir? (dev notta var, tasarımda düğüm yok)

- **Karar:** Yeni öğe eklemeden: yıldız pili → Sıradaki bina; Sıradaki bina 'Bölüm oyna' → Bölüm seç; OYNA → sıradaki bölüm
- **Gerekçe:** Figma city_home (ref/city_home.png, IR) yalnızca yıldız pili, coin pili, dişli ve 'OYNA / Bölüm 9' içeriyor; Bölüm seç/Sıradaki bina düğümü yok, bu yüzden b tasarımda olmayan öğe ekliyor. OYNA'nın 'Bölüm 9' alt yazısı doğrudan sıradaki bölümü başlatmayı gösteriyor (c bununla çelişiyor); a görünümü değiştirmeden dev notlarındaki tüm hedeflere (yıldız pili → Sıradaki bina → 'Bölüm oyna' → Bölüm seç) ulaşıyor. spec.json'da description alanı yok, bu yüzden karar Figma tasarımına dayanıyor.
- **Nasıl verildi:** konsey · 1 tur · $0.26
  - f2f-product-critic (tur 1): support → a — ir/screens/city_home.json ve ref/city_home.png: ana sayfada yalnızca StarPill, CoinPill, SettingsButton ve PlayButton (OYNA / 'Bölüm 9') var; Figma'da Bölüm seç ya da Sıradaki bina düğümü yok. Bölüm seç'e stars_missing ve building_next akışlarından ulaşılabiliyor.
  - f2f-design-critic (tur 1): support → a — ir/screens/city_home.json: tree'de yalnızca CityHomeImage (arka plan), TopBar (StarPill 60:1859, CoinPill 60:1864, SettingsButton 60:1867) ve OYNA/'Bölüm 9' düğmesi var. ref/city_home.png'de Bölüm seç ya da Sıradaki bina düğümü görünmüyor. B seçeneği bu ikisini ekleyerek tasarımda olmayan öğe koyar. building_next.png ve stars_missing.png ekranları zaten var; Bölüm seç ekranına (ref/section_select.png) onlardan geçilebilir.
- **Değiştirmek için:** .f2f/plan.json city_home navigasyonu (StarPill → building_next, PlayButton → level_intro) ve lib/presentation/city_home/view/mixin içindeki onStarPillTap / onPlayTap yönlendirmeleri

## D-004 · Mağaza yok: coin yetersizken (ek süre, renk kutusu) ne olacak?

- **Karar:** Mağaza yok: yetersiz coin'de 'Yetersiz coin' kartı (hint_no_coin düzeni, fiyat metni değişken: 100 / 150); coin pilleri dokunulmaz
- **Gerekçe:** Figma'da mağaza ekranı yok; hint_no_coin karesi yetersiz coin durumunu 'Yetersiz coin' kartı, 'Bölüm bitirerek coin kazanırsın' metni ve tek 'Oynamaya devam et' düğmesiyle zaten tanımlıyor. Fiyatlar (İpucu 100, Renk Kutusu 150) aynı görselde görünüyor. spec.json'da description olmadığından prompt bir mağaza da istemiyor.
- **Nasıl verildi:** konsey · 1 tur · $0.19
  - f2f-product-critic (tur 1): support → a — Figma'da mağaza karesi yok (spec.json ekran listesinde store/shop ekranı yok); hint_no_coin (.f2f/ir/screens/hint_no_coin.json, ref/hint_no_coin.png) ve out_of_moves (.f2f/ir/screens/out_of_moves.json) düzeni mevcut ve ek ekran gerektirmiyor; D-004 bağlamındaki 'Figma'da mağaza karesi yok' notu b seçeneğini tasarım sadakatiyle çelişir hale getiriyor.
  - f2f-arch-critic (tur 1): support → a — rules/arch_rules.yaml AR-07 (satır 77-82: showDialog/SnackBar yasak) ve AR-25 (satır 226-230: sheet useRootNavigator=true); .f2f/ir/screens/building_renewed.json:585 (intent action:open_store, target null) ve :602 (not: bu pill için hedef tanımlı değil)
- **Değiştirmek için:** Yetersiz coin kartı: plan.json'daki hint_no_coin dialog'u (core/dialogs, AppDialogs). Fiyat metni ek süre / renk kutusu / ipucu için değişken. Coin pili: building_renewed (ve oyun HUD'u) coin pill widget'ında open_store dokunma davranışı kaldırıldı. İleride mağaza istenirse yeni route + pill onTap buraya bağlanır.

## D-005 · Öğreticide 'Öğreticiyi atla' butonu var, dev not 'Atla yok' diyor

- **Karar:** Buton gösterilir ve çalışır: tutorialSeen=true, şehre git
- **Gerekçe:** Figma tutorial frame'inde 'Öğreticiyi atla' butonu çizili ve intent'i tanımlı (IR 11:150, satır 2445/2694); prompt bu konuda bir şey söylemediği için tasarım tek satırlık 'Atla yok' dev notundan önce gelir ve AR-26 görünen eylemin çalışmasını şart koşar. Notun 'yarım kalırsa baştan başlar' kısmı atlanmayan durumda korunur.
- **Nasıl verildi:** konsey · 1 tur · $0.24
  - f2f-product-critic (tur 1): support → a — tutorial.json: 11:150 kind=button, SkipRowButtonLabel 'Öğreticiyi atla' (i18nKey tutorial.skip_button), intent action:ogreticiyi_atla; dev notu 'Atla yok' (çelişki açık, ir notes satır 2703 ve 2711); AR-26 gereği görünen eylem çalışmalı; mobil puzzle oyunlarında atlama alışılmış kalıp
  - f2f-design-critic (tur 1): support → a — ref/tutorial.png: tahta ile alt güçlendirici çubuğu arasında ortalanmış belirgin krem pill buton 'Öğreticiyi atla'; ir/screens/tutorial.json satır 2445 (value 'Öğreticiyi atla'), 2694 (intent action:ogreticiyi_atla), 2703 (çelişki notu)
- **Değiştirmek için:** lib/presentation/tutorial/view/mixin/tutorial_view_mixin.dart: Öğreticiyi atla handler'ı (tutorialSeen=true + şehir route'u) ve tutorial view'daki skip butonu (i18n tutorial.skip_button)

## D-006 · section_locked karesinin arka planı section_select'ten farklı bir bölüm listesi yerleşimi

- **Karar:** Tek yerleşim section_select; kilitli uyarısı onun üstünde dialog — section_locked golden'ında arka plan farkı kabul
- **Gerekçe:** spec.json'da description boş olduğu için Figma belirleyici: section_select'in kendi karesi var (94:2057, '20 bölüm' ızgarası + 'Geri'). section_locked karesinde asıl içerik dialog; 'Bölüm 9'u oyna' eylemi de dialogun içinde. Arka plandaki ilerleme kartı dialogun altında kalan eski bir yerleşim; ana ekrana taşınırsa section_select tasarımından sapılır.
- **Nasıl verildi:** konsey · 1 tur · $0.19
  - f2f-product-critic (tur 1): support → a — .f2f/ref/section_locked.png (kilit diyaloğunun içinde 'Bölüm 9'u oyna' ve 'Tamam'); .f2f/ref/section_select.png ve .f2f/ir/screens/section_select.json (bölüm ızgarası + alt 'Geri'); section_locked arka planı (8/20, 'Sıradaki', 'Şehre dön') diyaloğun altında kalan kopya
  - f2f-arch-critic (tur 1): support → a — rules/arch_rules.yaml:76-83 (AR-07: presentation altında showDialog yasak, AppDialogs.instance.showX kullanılır); docs/ARCHITECTURE_RULES.md §6 ve §4 (widget yalnızca data + callback alır); section_locked içeriği diyalogda olduğu için section_select BLoC'una ek state (ilerleme, sıradaki bölüm) gerekmez (AR-28 / §8 — aynı veri iki ekranda ayrı yüklenmez)
- **Değiştirmek için:** lib/presentation/section_select/view (bölüm listesi yerleşimi) ve core/dialogs içindeki kilitli bölüm dialogu (AppDialogs); golden farkı .f2f/visual_map.json'daki section_locked kaydında
