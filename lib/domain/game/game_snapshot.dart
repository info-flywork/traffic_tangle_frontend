import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:traffic_tangle/domain/game/level.dart';

/// Oturumun durumu.
enum SessionStatus { playing, cleared, outOfTime, outOfMoves }

/// İpucunun yönü (ekranda "sola kaydır" gibi).
enum HintDirection { left, right, up, down }

/// Tahtadaki aracın değişmez görüntüsü.
class CarView extends Equatable {
  const CarView({
    required this.id,
    required this.color,
    required this.axis,
    required this.row,
    required this.col,
    required this.thawIn,
    this.body,
    this.shell,
  });

  final int id;

  /// Gerçek renk. Donmuşken ekranda gizlenir (img_car_frozen_2).
  final CarColor color;
  final CarAxis axis;

  /// Sol üst hücre.
  final int row;
  final int col;

  /// Çözülmesi için kalan çıkış (0 = serbest).
  final int thawIn;

  /// Yılan otobüsün hücreleri (baştan kuyruğa); düz araçta null.
  /// [row] / [col] gövdenin sınır kutusunun sol üstü.
  final List<(int, int)>? body;

  /// Henüz bırakılmamış dış çerçeve rengi (iki renkli araç).
  final CarColor? shell;

  bool get isSnake => body != null;

  bool get isFrozen => thawIn > 0;

  int get length => body?.length ?? color.carLength;

  int get width => body != null
      ? body!.map((c) => c.$2).reduce(math.max) - col + 1
      : axis == CarAxis.horizontal
      ? length
      : 1;

  int get height => body != null
      ? body!.map((c) => c.$1).reduce(math.max) - row + 1
      : axis == CarAxis.vertical
      ? length
      : 1;

  @override
  List<Object?> get props => [id, color, axis, row, col, thawIn, body, shell];
}

/// Kenardaki kapının görüntüsü.
class GateView extends Equatable {
  const GateView({
    required this.gate,
    required this.isOpen,
    required this.lockProgress,
  });

  final Gate gate;

  /// Kilitsiz ya da kilidi açılmış.
  final bool isOpen;

  /// Kilit koşulunun ilerlemesi (çıkan araç sayısı).
  final int lockProgress;

  bool get isLocked => !isOpen;

  @override
  List<Object?> get props => [gate, isOpen, lockProgress];
}

/// İpucu: doğru araç, yön, hücre ve hedef kapı. Hamle sayılmaz; bir sonraki
/// hamleye kadar görünür.
class GameHint extends Equatable {
  const GameHint({
    required this.car,
    required this.color,
    required this.direction,
    required this.cells,
    required this.exits,
    this.gate,
  });

  final int car;
  final CarColor color;
  final HintDirection direction;

  /// Kaydırılacak hücre (çıkışta kapıya kadar).
  final int cells;

  /// Bu hamleyle araç kapıdan çıkar.
  final bool exits;

  /// Vurgulanacak kapı (aracın rengindeki, hattındaki kapı).
  final Gate? gate;

  @override
  List<Object?> get props => [car, color, direction, cells, exits, gate];
}

/// Oturumun değişmez anlık görüntüsü — BLoC state'i, çizim, golden.
class GameSnapshot extends Equatable {
  const GameSnapshot({
    required this.levelNumber,
    required this.rows,
    required this.cols,
    required this.cars,
    required this.gates,
    required this.exitedByColor,
    required this.totalByColor,
    required this.movesUsed,
    required this.moveLimit,
    required this.timeLeft,
    required this.timeTotal,
    required this.frozenFor,
    required this.status,
    this.hint,
  });

  final int levelNumber;
  final int rows;
  final int cols;

  /// Tahtada kalan araçlar.
  final List<CarView> cars;
  final List<GateView> gates;

  /// HUD "Kalan araçlar": çıkan / toplam, renk başına (yalnızca bölümde
  /// olan renkler).
  final Map<CarColor, int> exitedByColor;
  final Map<CarColor, int> totalByColor;

  final int movesUsed;

  /// Hamle sınırı (satın alınan dahil); null = sınırsız.
  final int? moveLimit;

  /// Kalan süre (sn) — canlı değer kontrolcünün ValueNotifier'ında.
  final double timeLeft;
  final double timeTotal;

  /// Dondurmanın kalan süresi (sn).
  final double frozenFor;
  final SessionStatus status;
  final GameHint? hint;

  int? get movesLeft {
    final limit = moveLimit;
    if (limit == null) return null;
    final left = limit - movesUsed;
    return left < 0 ? 0 : left;
  }

  int get carsLeft => cars.length;

  int get carsExited => exitedByColor.values.fold(0, (a, b) => a + b);

  bool get isPlaying => status == SessionStatus.playing;

  @override
  List<Object?> get props => [
    levelNumber,
    rows,
    cols,
    cars,
    gates,
    exitedByColor,
    totalByColor,
    movesUsed,
    moveLimit,
    timeLeft,
    timeTotal,
    frozenFor,
    status,
    hint,
  ];
}
