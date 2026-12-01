import 'package:flutter/widgets.dart';

/// Hareket token'ları (skill: flutter-motion, yoğunluk: orta). Kodda sihirli
/// süre / eğri yok (AR-34) — Figma prototipinde süre / eğri varsa token'lar
/// onunla güncellenir. "Hareketi azalt" açıksa süreler 0.
abstract final class AppMotion {
  /// Küçük öğe: ikon değişimi, basma, anahtar.
  static const Duration fast = Duration(milliseconds: 150);

  /// Durum geçişi, kart, sheet içi.
  static const Duration medium = Duration(milliseconds: 250);

  /// Sayfa / büyük öğe.
  static const Duration slow = Duration(milliseconds: 400);

  /// Liste girişinde öğeler arası kademe (en fazla 8 öğe).
  static const Duration stagger = Duration(milliseconds: 40);

  /// Yükleniyor göstergesi bundan önce görünmez (hızlı cevapta yanıp sönme
  /// yok).
  static const Duration indicatorDelay = Duration(milliseconds: 150);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Cubic(0.2, 0, 0, 1);
  static const Curve exit = Curves.easeInCubic;

  /// Hareketi azalt açıksa sıfır süre.
  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : d;
}
