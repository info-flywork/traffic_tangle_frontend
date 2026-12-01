# Traffic Tangle — backend tasarımı

Oyun backend'i (Eggbrella / Woodbloom kalıbı). Giriş **cihazla** yapılır (`AUTH_MODE=device`; `/auth/device` ve
`/auth/refresh` şablonda hazır). Firebase, OneSignal ve e-posta yok. Sunucu ekonomide yetkilidir: coin, yıldız ve
güçlendirici stoğu sunucuda tutulur. Uygulama çevrimdışı da oynanır: değişiklik önce cihazda yapılır, istek
`Idempotency-Key` ile kuyruğa yazılır, sunucunun cevabındaki `progress` yerel kaydın üstüne yazılır.

## Modül `game` (migration bloğu 100)

| Uç | Ne yapar | Hatalar |
|---|---|---|
| `GET /me/bootstrap` | `{ progress, next_building, premium, server_time }`. Oyuncu kaydı yoksa oluşturur (300 coin, 2 Süreyi Dondur, 1 Sihirli Çubuk) | — |
| `GET /me/progress` | `PlayerProgress` (tembel tazeleme) | — |
| `PATCH /me/progress` | `last_played_level`, `tutorial_seen`, `finale_shown` (bayraklar yalnızca `true` olabilir) | LEVEL_LOCKED, FINALE_NOT_REACHED |
| `POST /levels/:number/complete` | `{moves_used, duration_ms}` alır. Sonuç kırpılır, ödül verilir; `{ result: LevelResult, progress }` döner | NOT_FOUND, LEVEL_LOCKED |
| `POST /wallet/spend` | `{reason: hint\|color_box\|extra_time\|extra_moves, level_number}` alır. Fiyat sunucuda belirlenir | INSUFFICIENT_COINS, LEVEL_LOCKED |
| `POST /boosters/:type/use` | `freeze_time` ya da `magic_wand` stoğunu 1 azaltır | OUT_OF_STOCK, NOT_FOUND |
| `GET /city/next-building` | Yenilenmemiş ilk bina; hepsi yenilendiyse `null` | — |
| `POST /buildings/:id/renew` | Yıldız eşiği karşılanıyorsa +200 coin verir; `{ building, reward, progress }` döner | STARS_MISSING `{required, current}`, BUILDING_LOCKED, NOT_FOUND |

Tablolar:
- `players`: bakiye, yıldız, açık bölüm, stoklar ve bayraklar
- `level_completions`: PK `(user_id, level_number)`
- `game_results`: ham değer + kırpılmış değer + `flagged`
- `currency_ledger`: coins / freeze_time / magic_wand
- `game_worlds`: 10 kayıt, tohum verisi
- `buildings`: 100 kayıt, tohum verisi `assets/data/buildings.json`'dan
- `building_renewals`: PK `(user_id, building_id)`

Kullanıcıya bağlı tablolarda FK `users ON DELETE CASCADE` tanımlı; hesap silme şablonda hazır.

### Ekonomi (`game_config.js`, `GameConfig` ile aynı değerler)

- **Bölüm bitince:**
  - Her bitişte +50 coin.
  - İlk bitişte +1 yıldız.
  - Dünya sonu (20, 40 … 180) ilk bitişte +500 coin ve iki güçlendirici stoğuna +1.
  - 200. bölüm ilk bitişte +1000 coin ve stoklara +1.
- **Fiyatlar:**
  - İpucu 100 (B01–B03'te ücretsiz)
  - Renk Kutusu 150
  - +15 sn 100
  - +5 hamle 100
- **Bina yenileme:** +200 coin. Yıldız harcanmaz, yalnızca eşik olarak kullanılır.
- **Kırpma:** Süre en fazla 1 saat, hamle en fazla 999 sayılır. Şu durumlarda sonuç `flagged` olur:
  - süre 1,5 sn'den kısaysa
  - saniyede 6 hamleden fazla yapılmışsa

  `flagged` sonuçta coin verilmez, ama yıldız ve kilit açılır. Ham değer saklanır.
- **Her değişiklik:**
  - transaction içinde, `players` satırı `FOR UPDATE` ile kilitlenerek yapılır
  - deftere yazılır
  - `Idempotency-Key` ile tekrarı zararsızdır

## Ekranlar

| Ekran | Uç |
|---|---|
| Splash | Sessiz `POST /auth/device`, ardından `GET /me/bootstrap`. Ağ yoksa yerel kayıtla devam eder |
| Diğer ekranlar | Açılışta istek atmaz, depodan okur |
| `game` | Yalnızca eylem uçları (iyimser güncelleme + kuyruk) |
| `building_next` | Yenile → `POST /buildings/:id/renew` |

## Cihazda kalanlar

- Yarım tahta (SavedGame)
- Ses ayarları
- Bölüm verisi ve çözücü
- Süre ve hamle sayacı
- Yerel bildirimler

## Karar bekleyen

**premium-benefit:** Uygulamada paywall yok. Premium ne verecek?
- Geçici varsayılan: ipucu her bölümde ücretsiz (`PREMIUM_FREE_HINT`).
- Ürünler: `traffictangle_premium_monthly`, `traffictangle_premium_yearly`.
