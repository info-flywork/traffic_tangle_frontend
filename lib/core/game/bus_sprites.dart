import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:traffic_tangle/domain/game/level.dart';

/// Figma "Solucan Parçaları (3D)": her renk için ön (baş) ve arka (kuyruk)
/// otobüs görseli. Burun / arka görselin üst kenarında; alt kenar gövdeye
/// bağlanır. Gövde genişliği görselde 200 px (240 px tekerleklerle).
abstract final class BusSprites {
  static const double bodyPx = 200;

  static final Map<String, ui.Image> _images = {};
  static Future<void>? _loading;

  static bool get ready => _images.length == CarColor.values.length * 2;

  static ui.Image? of(CarColor color, {required bool head}) =>
      _images['${color.name}_${head ? 'head' : 'tail'}'];

  /// Bir kez yüklenir; sonraki çağrılar aynı işi bekler.
  static Future<void> load() => _loading ??= _load();

  static Future<void> _load() async {
    for (final c in CarColor.values) {
      for (final part in const ['head', 'tail']) {
        final data = await rootBundle.load(
          'assets/images/img_bus_${c.name}_$part.png',
        );
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        _images['${c.name}_$part'] = (await codec.getNextFrame()).image;
      }
    }
  }
}
