/// Traffic Tangle'ın bütün ayar sabitleri — kural, zaman, ekonomi, zorluk
/// eğrisi tek yerde. Kodda sihirli sayı yok; değiştirmek için yalnızca burası.
///
/// Birimler: süre saniye, hamle = aracın oturduğu yeni hücre (kapıdan çıkış
/// da 1 hücre sayılır), para = coin.
abstract final class GameConfig {
  // ---------------------------------------------------------------- İlerleme
  /// Toplam bölüm (10 dünya × 20).
  static const int levelCount = 200;

  /// Dünya (kasaba) sayısı.
  static const int worldCount = 4;

  /// Dünya başına bölüm.
  static const int levelsPerWorld = 50;

  // ---------------------------------------------------------------- Can
  /// En fazla can.
  static const int maxLives = 5;

  /// Bir canın yenilenme süresi.
  static const Duration lifeRegen = Duration(minutes: 30);

  /// Mağazada canları doldurma fiyatı (coin).
  static const int livesRefillPrice = 300;

  // ---------------------------------------------------------------- Ekonomi
  /// Yeni oyuncunun başlangıç bakiyesi (coin).
  static const int startCoins = 300;

  /// Her bölüm bitişinde (tekrar oynamada da) kazanılan coin.
  static const int levelReward = 5;

  /// Dünyanın son bölümü (20, 40 …) ilk kez bitince ek coin.
  static const int worldReward = 500;

  /// 200. bölüm ilk kez bitince ek coin.
  static const int finaleReward = 1000;

  /// Bina yenileme ödülü (CityRepository → ProgressRepository.addCoins).
  static const int buildingRenewReward = 200;

  /// İlk bitişte kazanılan yıldız (tekrar oynamada 0).
  static const int starsPerLevel = 1;

  /// İpucu fiyatı (coin).
  static const int hintPrice = 100;

  /// İpucunun ücretsiz olduğu son bölüm (B01–B03).
  static const int freeHintUntilLevel = 3;

  /// Renk Kutusu fiyatı (coin).
  static const int colorBoxPrice = 150;

  /// "+15 saniye" fiyatı (coin).
  static const int extraTimePrice = 100;

  /// "+5 hamle" fiyatı (coin; hamle sınırlı bölümde hamle bitince).
  static const int extraMovesPrice = 100;

  /// Süreyi Dondur başlangıç stoğu.
  static const int startFreezeTime = 2;

  /// Sihirli Çubuk başlangıç stoğu.
  static const int startMagicWand = 1;

  /// Dünya ilk kez bitince her güçlendiriciden eklenen adet.
  static const int boosterPerWorld = 1;

  // ------------------------------------------------------------ Güçlendirici
  /// Süreyi Dondur: sayacın durduğu süre (sn). Üst üste kullanım eklenir.
  static const double freezeSeconds = 10;

  /// "+15 saniye satın al": süre bitince eklenen süre (sn).
  static const double extraTimeSeconds = 30;

  /// "+5 hamle": hamle bitince eklenen hamle.
  static const int extraMoves = 5;

  // ------------------------------------------------------------ Uyarılar
  /// Kalan hamle bu sayıya inince bir kez "Son 3 hamle" (LowMoves).
  static const int lowMovesThreshold = 3;

  /// Kalan süre bu sayıya inince bir kez "süre azalıyor" (LowTime) — ses.
  static const double lowTimeSeconds = 10;

  /// Yanlış kapı / kilitli kapı bandının kendiliğinden kapanma süresi (sn).
  static const double noticeSeconds = 4.5;

  // ------------------------------------------------------------ Süre eğrisi
  /// Bölüm süresi = çözümü oynama süresi + [timeBaseSeconds] pay.
  /// Oynama: her sürükleme [timePerDragSeconds] (aracı bul, tut, bırak) +
  /// sürüklenen her hücre [timePerCellSeconds].
  static const int timeBaseSeconds = 12;
  static const double timePerDragSeconds = 1.2;
  static const double timePerCellSeconds = 0.15;

  /// Süre bu adıma yukarı yuvarlanır (sn) — "01:25" gibi düzgün değerler.
  static const int timeRoundSeconds = 5;

  /// Bölüm süresinin alt / üst sınırı (sn).
  static const int timeMinSeconds = 20;

  /// Son kaç saniyede "süre daralıyor" uyarısı (kırmızı parıltı, titreme).
  static const int urgentSeconds = 10;

  /// İki renkli araçlar bu bölümden sonra, 5 bölümde 2 kez görünür.
  static const int twoColorFromLevel = 26;
  static int twoColorCountFor(int level) {
    if (level < twoColorFromLevel) return 0;
    if (level % 5 != 2 && level % 5 != 4) return 0;
    return level >= 100 ? 2 : 1;
  }

  static const int timeMaxSeconds = 240;

  // ------------------------------------------------------------ Hamle sınırı
  /// Hamle sınırı bu bölümden itibaren tek numaralı bölümlerde vardır (B07,
  /// B09 Figma örnekleri). Öğretici bölümlerde yok.
  static const int moveLimitFromLevel = 5;

  /// Hamle sınırı = çözücünün hamlesi × çarpan + pay (yuvarlanır).
  static const double moveLimitFactor = 1.4;
  static const int moveLimitSlack = 3;

  // ------------------------------------------------------------ Zorluk eğrisi
  /// Öğretici kolaylığındaki bölümler (B01–B03): araçlar doğrudan çıkar.
  static const int easyUntilLevel = 3;

  /// 7×7 tahta bu bölümden itibaren; 8×8 her 10. bölümde ve [bigBoardAll]'dan
  /// sonra hepsinde.
  static const int boardGrowFromLevel = 50;
  static const int bigBoardAll = 100;

  /// Kilitli kapı: B09 (elle) ve bu bölümden sonra her [lockEvery]. bölüm.
  static const int lockFromLevel = 15;
  static const int lockEvery = 3;

  /// İki kilitli kapı bu bölümden itibaren.
  static const int doubleLockFromLevel = 80;

  /// Donmuş araç bu bölümden itibaren her [frozenEvery]. bölümde ve her
  /// 10. bölümde.
  static const int frozenFromLevel = 40;
  static const int frozenEvery = 4;

  /// Bir bölümdeki en çok donmuş araç.
  static const int frozenMax = 4;

  /// Tahta boyutuna göre en çok araç.
  static int maxCarsFor(int size) => switch (size) {
    <= 6 => 8,
    7 => 12,
    _ => 18,
  };

  /// Bölümün tahta boyutu (kare).
  static int boardSizeFor(int level) {
    if (level < boardGrowFromLevel) return 6;
    if (level >= bigBoardAll || level % 10 == 0) return 8;
    return 7;
  }

  /// Bölümdeki araç sayısı: dünya 1'de 2 → 7; sonra 18'e kadar artar. Her
  /// dünyanın ilk bölümleri bir önceki dünyanın sonundan biraz kolaydır
  /// (testere dişi) — yeni kasabaya rahat giriş.
  static int carCountFor(int level) {
    final idx = (level - 1) % levelsPerWorld;
    final int raw;
    if (level <= levelsPerWorld) {
      raw = 2 + (idx * 5 / (levelsPerWorld - 1)).round();
    } else {
      final progress =
          (level - levelsPerWorld - 1) / (levelCount - levelsPerWorld - 1);
      final saw = (idx / (levelsPerWorld - 1)) * 2 - 1;
      raw = (5 + 13 * progress + saw).round();
    }
    final size = boardSizeFor(level);
    return raw.clamp(2, maxCarsFor(size));
  }

  /// Bölümdeki donmuş araç sayısı.
  static int frozenCountFor(int level) {
    if (level < frozenFromLevel) return 0;
    if (level % frozenEvery != 0 && level % 10 != 0) return 0;
    return (1 + (level - frozenFromLevel) ~/ 40).clamp(1, frozenMax);
  }

  /// Bütün araçlar yılan otobüs (öğretici hariç): tahtaya sığan en çok
  /// yılan — hücrelerin ~%55'i, ortalama 3,5 hücrelik gövdeyle.
  static int snakeCapFor(int size) => (size * size * 0.55 / 3.5).floor();

  /// Yılan gövdesinin en kısa / en uzun hücre sayısı.
  static const int snakeMinLength = 3;
  static const int snakeMaxLength = 4;

  /// Üretilen bölümlerde yılanlarla dolmayan kare sayısı: kolayda 5,
  /// normalde 4, zorda 3 (az boşluk = daha sıkışık bulmaca).
  static const int emptyCellsEasy = 4;

  /// Son aracın çıkış animasyonu bittikten sonra sonuç ekranı açılmadan
  /// önceki ek bekleme.
  static const Duration levelCompleteDelay = Duration(milliseconds: 500);
  static const int emptyCellsNormal = 4;
  static const int emptyCellsHard = 3;

  /// Bölümdeki kilitli kapı sayısı.
  static int lockCountFor(int level) {
    if (level < lockFromLevel || level % lockEvery != 0) return 0;
    return level >= doubleLockFromLevel ? 2 : 1;
  }

  /// Bölümün hamle sınırı olup olmadığı.
  static bool hasMoveLimit(int level) =>
      level >= moveLimitFromLevel && level.isOdd;

  /// Çözücünün sürükleme ve hücre sayısından bölüm süresi (sn).
  static int timeLimitFor({required int drags, required int cells}) {
    final play = drags * timePerDragSeconds + cells * timePerCellSeconds;
    final raw = play.ceil() + timeBaseSeconds;
    final rounded = (raw / timeRoundSeconds).ceil() * timeRoundSeconds;
    return rounded.clamp(timeMinSeconds, timeMaxSeconds);
  }

  /// Çözücünün hamle sayısından hamle sınırı.
  static int moveLimitFor(int solutionMoves) =>
      (solutionMoves * moveLimitFactor).ceil() + moveLimitSlack;

  // ------------------------------------------------------------ Üretici
  /// Bölüm tohumu: aynı bölüm her cihazda aynı tahta.
  static int seedFor(int level) => 0x7A11C + level * 7919;

  /// Bir bölüm için denenen rastgele tahta sayısı (en zoru seçilir).
  static const int generatorAttempts = 40;

  /// Çözücünün bir aşamada gezdiği en çok durum (ipucu cihazda anında).
  static const int solverNodeLimit = 20000;

  /// Üreticinin hedeflediği en az "düşünme" aşaması (çözüm sırasında doğrudan
  /// çıkamayan araç için gereken yer açma) — bölüm numarasıyla artar.
  static int targetPhasesFor(int level) {
    if (level <= easyUntilLevel) return 0;
    if (level <= levelsPerWorld) return 1 + (level - easyUntilLevel) ~/ 6;
    return (2 + (level - levelsPerWorld) ~/ 30).clamp(2, 8);
  }
}
