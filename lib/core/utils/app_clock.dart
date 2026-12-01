/// Uygulamanın "şimdi"si. Ekranda tarih / göreli zaman ("bugün", "dün")
/// gösteren kod `DateTime.now()` yerine bunu okur: golden testleri günü
/// sabitler, tarih yazan ekranlar her gün kendiliğinden kırılmaz (AR-40).
abstract final class AppClock {
  static DateTime Function() now = DateTime.now;
}
