import 'package:flutter/services.dart';

/// Dokunsal geri bildirim (skill: flutter-motion): seçim → hafif tık, başarı
/// → hafif darbe, hata → güçlü darbe. Gösteriş için kullanma; anlamlı anlarda.
abstract final class AppHaptics {
  static Future<void> selection() => HapticFeedback.selectionClick();
  static Future<void> success() => HapticFeedback.lightImpact();
  static Future<void> error() => HapticFeedback.heavyImpact();
}
