// Bölüm kataloğunu üretir: assets/levels/levels.json (200 bölüm, her biri
// çözücüyle doğrulanmış). Motor saf Dart olduğu için Flutter'sız çalışır:
//
//   dart run tool/generate_levels.dart
//
// Tohumlar GameConfig.seedFor'dan; aynı kod aynı dosyayı üretir.
import 'dart:convert';
import 'dart:io';

import 'package:traffic_tangle/domain/game/game_config.dart';
import 'package:traffic_tangle/domain/game/level_generator.dart';

void main() {
  const generator = LevelGenerator();
  final watch = Stopwatch()..start();
  final levels = <Map<String, dynamic>>[];
  for (var n = 1; n <= GameConfig.levelCount; n++) {
    final level = generator.generate(n);
    levels.add(level.toJson());
    stdout.writeln(
      'B${n.toString().padLeft(3, '0')} ${level.rows}x${level.cols} '
      '${level.cars.length} araç, çözüm ${level.solutionMoves} hamle, '
      'süre ${level.timeLimitSeconds} sn'
      '${level.moveLimit == null ? '' : ', sınır ${level.moveLimit}'}'
      ' ${level.features.map((f) => f.name).join(',')}',
    );
  }
  final file = File('assets/levels/levels.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(
      '${const JsonEncoder.withIndent(null).convert({'levels': levels})}\n',
    );
  stdout.writeln('✔ ${file.path} (${watch.elapsed.inSeconds} sn)');
}
