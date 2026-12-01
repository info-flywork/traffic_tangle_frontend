import 'package:flutter/services.dart';

/// Desteklenen ekran yönleri — üretildi: tools/platform_config.py
/// (Figma frame yönlerinden: portrait). Boş liste = tüm yönler.
abstract final class AppOrientation {
  static const List<DeviceOrientation> preferred = [
    DeviceOrientation.portraitUp,
  ];
}
