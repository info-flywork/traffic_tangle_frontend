import 'package:equatable/equatable.dart';

/// Araç / kapı rengi. Sembol, renk körü oyuncu için (Figma'daki ★ ● ▲ ■).
enum CarColor {
  red('★'),
  blue('●'),
  yellow('▲'),
  green('■');

  const CarColor(this.symbol);

  final String symbol;

  /// Sarı araçlar otobüstür (img_car_yellow_3), diğerleri otomobil.
  int get carLength => this == yellow ? 3 : 2;

  static CarColor parse(String value) =>
      values.firstWhere((c) => c.name == value);
}

/// Aracın kayabildiği eksen.
enum CarAxis { horizontal, vertical }

/// Kapının bulunduğu tahta kenarı.
enum GateSide {
  top,
  bottom,
  left,
  right;

  /// Bu kenardan çıkan aracın ekseni.
  CarAxis get axis =>
      this == left || this == right ? CarAxis.horizontal : CarAxis.vertical;

  /// Kapıya doğru kayma yönü (+1 sağ / aşağı, -1 sol / yukarı).
  int get direction => this == right || this == bottom ? 1 : -1;

  static GateSide parse(String value) =>
      values.firstWhere((s) => s.name == value);
}

/// Giriş bandında anlatılan bölüm özelliği (metni ekran seçer).
enum LevelFeature {
  /// B01 — öğretici adımları.
  tutorial,

  /// Hamle sınırı var (intro: "Hamle sınırı: N").
  moveLimit,

  /// Kilitli kapı var (koşul [GateLock]).
  lockedGate,

  /// Donmuş araç var.
  frozenCars,

  /// İlk 7×7 / 8×8 tahta ya da yoğun tahta.
  bigBoard,

  /// Yeni düzen (dünyanın ilk bölümleri, Figma B12).
  newLayout,

  /// Yılan otobüs var (kıvrık gövde, sürükleyerek kapısına gider).
  snakes,

  /// Sabit gri engel blokları var (Figma Bölüm B).
  blocks,

  /// İki renkli araç var: önce dış çerçeve rengindeki kapı, sonra kendi.
  twoColor;

  static LevelFeature parse(String value) =>
      values.firstWhere((f) => f.name == value);
}

/// Kilitli kapının açılma koşulu: [count] adet [color] araç çıkınca.
class GateLock extends Equatable {
  const GateLock({required this.color, required this.count});

  factory GateLock.fromJson(Map<String, dynamic> json) => GateLock(
    color: CarColor.parse(json['color'] as String),
    count: json['count'] as int,
  );

  final CarColor color;
  final int count;

  Map<String, dynamic> toJson() => {'color': color.name, 'count': count};

  @override
  List<Object?> get props => [color, count];
}

/// Tahta kenarındaki renkli kapı. [index]: üst / alt kenarda sütun, sol / sağ
/// kenarda satır.
class Gate extends Equatable {
  const Gate({
    required this.id,
    required this.side,
    required this.index,
    required this.color,
    this.lock,
  });

  factory Gate.fromJson(Map<String, dynamic> json) => Gate(
    id: json['id'] as int,
    side: GateSide.parse(json['side'] as String),
    index: json['index'] as int,
    color: CarColor.parse(json['color'] as String),
    lock: json['lock'] == null
        ? null
        : GateLock.fromJson(json['lock'] as Map<String, dynamic>),
  );

  final int id;
  final GateSide side;
  final int index;
  final CarColor color;

  /// Varsa kapı bu koşul sağlanana kadar kilitli.
  final GateLock? lock;

  Map<String, dynamic> toJson() => {
    'id': id,
    'side': side.name,
    'index': index,
    'color': color.name,
    if (lock != null) 'lock': lock!.toJson(),
  };

  @override
  List<Object?> get props => [id, side, index, color, lock];
}

/// Bölümün başlangıçtaki aracı. ([row], [col]) aracın sol üst hücresi.
class CarSpec extends Equatable {
  const CarSpec({
    required this.id,
    required this.color,
    required this.axis,
    required this.row,
    required this.col,
    this.frozenFor = 0,
    this.body,
    this.shell,
  });

  /// Yılan otobüs: [body] hücreleri baştan kuyruğa (komşu hücreler, kıvrık
  /// olabilir). Sol üst hücre ve eksen gövdeden türetilir.
  factory CarSpec.snake({
    required int id,
    required CarColor color,
    required List<(int, int)> body,
    int frozenFor = 0,
    CarColor? shell,
  }) => CarSpec(
    id: id,
    color: color,
    axis: CarAxis.horizontal,
    row: body.map((c) => c.$1).reduce((a, b) => a < b ? a : b),
    col: body.map((c) => c.$2).reduce((a, b) => a < b ? a : b),
    frozenFor: frozenFor,
    body: body,
    shell: shell,
  );

  factory CarSpec.fromJson(Map<String, dynamic> json) {
    final body = json['body'] as List<dynamic>?;
    if (body != null) {
      return CarSpec.snake(
        id: json['id'] as int,
        color: CarColor.parse(json['color'] as String),
        body: [
          for (final c in body) ((c as List<dynamic>)[0] as int, c[1] as int),
        ],
        frozenFor: json['frozen'] as int? ?? 0,
        shell: json['shell'] == null
            ? null
            : CarColor.parse(json['shell'] as String),
      );
    }
    return CarSpec(
      id: json['id'] as int,
      color: CarColor.parse(json['color'] as String),
      axis: json['axis'] == 'v' ? CarAxis.vertical : CarAxis.horizontal,
      row: json['row'] as int,
      col: json['col'] as int,
      frozenFor: json['frozen'] as int? ?? 0,
    );
  }

  final int id;
  final CarColor color;
  final CarAxis axis;
  final int row;
  final int col;

  /// Donmuşsa çözülmesi için çıkması gereken araç sayısı (0 = donmuş değil).
  final int frozenFor;

  /// Yılan otobüsün hücreleri (baştan kuyruğa); düz araçta null.
  final List<(int, int)>? body;

  /// İki renkli araç: dıştaki çerçevenin rengi. Önce bu renkteki kapıdan
  /// geçip çerçeveyi bırakır, sonra kendi rengindeki kapıdan çıkar.
  final CarColor? shell;

  bool get isSnake => body != null;

  int get length => body?.length ?? color.carLength;

  Map<String, dynamic> toJson() => {
    'id': id,
    'color': color.name,
    'axis': axis == CarAxis.vertical ? 'v' : 'h',
    'row': row,
    'col': col,
    if (frozenFor > 0) 'frozen': frozenFor,
    if (shell != null) 'shell': shell!.name,
    if (body != null)
      'body': [
        for (final (r, c) in body!) [r, c],
      ],
  };

  @override
  List<Object?> get props => [
    id,
    color,
    axis,
    row,
    col,
    frozenFor,
    body,
    shell,
  ];
}

enum PuzzleKind { key, barrier, signal, mystery, garage, gold }

class PuzzleRule extends Equatable {
  const PuzzleRule(
    this.kind, {
    this.car,
    this.secondCar,
    this.gate,
    this.count = 1,
    this.cells = const [],
  });
  factory PuzzleRule.fromJson(Map<String, dynamic> j) => PuzzleRule(
    PuzzleKind.values.byName(j['kind'] as String),
    car: j['car'] as int?,
    secondCar: j['secondCar'] as int?,
    gate: j['gate'] as int?,
    count: j['count'] as int? ?? 1,
    cells: [
      for (final c in j['cells'] as List<dynamic>? ?? const [])
        ((c as List<dynamic>)[0] as int, c[1] as int),
    ],
  );
  final PuzzleKind kind;
  final int? car;
  final int? secondCar;
  final int? gate;
  final int count;
  final List<(int, int)> cells;
  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    if (car != null) 'car': car,
    if (secondCar != null) 'secondCar': secondCar,
    if (gate != null) 'gate': gate,
    if (count != 1) 'count': count,
    if (cells.isNotEmpty)
      'cells': [
        for (final (r, c) in cells) [r, c],
      ],
  };
  @override
  List<Object?> get props => [kind, car, secondCar, gate, count, cells];
}

/// Bölüm kataloğundaki tahta, süre ve özel kural.
class LevelDefinition extends Equatable {
  const LevelDefinition({
    required this.number,
    required this.rows,
    required this.cols,
    required this.cars,
    required this.gates,
    required this.timeLimitSeconds,
    this.moveLimit,
    this.features = const {},
    this.solutionMoves = 0,
    this.blocks = const [],
    this.holes = const [],
    this.rule,
  });

  factory LevelDefinition.fromJson(Map<String, dynamic> json) =>
      LevelDefinition(
        number: json['number'] as int,
        rule: json['rule'] == null
            ? null
            : PuzzleRule.fromJson(json['rule'] as Map<String, dynamic>),
        rows: json['rows'] as int,
        cols: json['cols'] as int,
        cars: [
          for (final c in json['cars'] as List<dynamic>)
            CarSpec.fromJson(c as Map<String, dynamic>),
        ],
        gates: [
          for (final g in json['gates'] as List<dynamic>)
            Gate.fromJson(g as Map<String, dynamic>),
        ],
        timeLimitSeconds: json['time'] as int,
        features: {
          for (final f in json['features'] as List<dynamic>? ?? const [])
            if (f != 'moveLimit') LevelFeature.parse(f as String),
        },
        solutionMoves: json['solution'] as int? ?? 0,
        blocks: [
          for (final b in json['blocks'] as List<dynamic>? ?? const [])
            ((b as List<dynamic>)[0] as int, b[1] as int),
        ],
        holes: [
          for (final b in json['holes'] as List<dynamic>? ?? const [])
            ((b as List<dynamic>)[0] as int, b[1] as int),
        ],
      );

  /// Metinle tahta (testler, golden fikstürleri, elle tanımlı bölümler).
  ///
  /// [board]: her satır bir tahta satırı. `.` boş; `R B Y G` yatay araç,
  /// `r b y g` dikey araç (harf aracın her hücresinde tekrarlanır, otomobil 2,
  /// otobüs 3 hücre). Araç kimlikleri satır satır okunma sırasıdır.
  /// [frozen]: araç kimliği → çözülmesi için çıkması gereken araç sayısı.
  ///
  /// [gates]: `'R@left:2'` (renk, kenar, satır / sütun); kilitli kapı
  /// `'G@bottom:1!R2'` (2 kırmızı araç çıkınca açılır).
  factory LevelDefinition.parse({
    required int number,
    required List<String> board,
    required List<String> gates,
    int timeLimitSeconds = 84,
    int? moveLimit,
    Map<int, int> frozen = const {},
    Set<LevelFeature> features = const {},
    List<(CarColor, List<(int, int)>)> snakes = const [],
    List<(int, int)> blocks = const [],
  }) {
    final rows = board.length;
    final cols = board.first.length;
    final seen = List.generate(rows, (_) => List.filled(cols, false));
    final cars = <CarSpec>[];
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final ch = board[r][c];
        if (ch == '.' || seen[r][c]) continue;
        final color = _colorOf(ch);
        final vertical = ch == ch.toLowerCase();
        final id = cars.length;
        for (var i = 0; i < color.carLength; i++) {
          seen[vertical ? r + i : r][vertical ? c : c + i] = true;
        }
        cars.add(
          CarSpec(
            id: id,
            color: color,
            axis: vertical ? CarAxis.vertical : CarAxis.horizontal,
            row: r,
            col: c,
            frozenFor: frozen[id] ?? 0,
          ),
        );
      }
    }
    for (final (color, body) in snakes) {
      final id = cars.length;
      cars.add(
        CarSpec.snake(
          id: id,
          color: color,
          body: body,
          frozenFor: frozen[id] ?? 0,
        ),
      );
    }
    final parsedGates = <Gate>[];
    for (final g in gates) {
      final m = RegExp(
        r'^([RBYG])@(\w+):(\d+)(?:!([RBYG])(\d+))?$',
      ).firstMatch(g)!;
      parsedGates.add(
        Gate(
          id: parsedGates.length,
          side: GateSide.parse(m.group(2)!),
          index: int.parse(m.group(3)!),
          color: _colorOf(m.group(1)!),
          lock: m.group(4) == null
              ? null
              : GateLock(
                  color: _colorOf(m.group(4)!),
                  count: int.parse(m.group(5)!),
                ),
        ),
      );
    }
    return LevelDefinition(
      number: number,
      rows: rows,
      cols: cols,
      cars: cars,
      gates: parsedGates,
      timeLimitSeconds: timeLimitSeconds,
      moveLimit: moveLimit,
      features: features,
      blocks: blocks,
    );
  }

  final PuzzleRule? rule;
  final int number;
  final int rows;
  final int cols;
  final List<CarSpec> cars;
  final List<Gate> gates;

  /// Süre sınırı (sn) — HUD "Süre 01:24".
  final int timeLimitSeconds;

  /// Hamle sınırı; null = yok.
  final int? moveLimit;
  final Set<LevelFeature> features;

  /// Üretici çözücünün bulduğu hamle sayısı (bilgi; süre buradan).
  final int solutionMoves;

  /// Sabit engel hücreleri (gri blok; hiçbir araç giremez).
  final List<(int, int)> blocks;

  /// Tahtadan çıkarılmış kenar hücreleri: tahta şekli dikdörtgen olmaz
  /// (girinti / köşe kesiği). Oyun mantığında duvar, görünümde çerçeve.
  final List<(int, int)> holes;

  /// Tahtaya ait (delik olmayan) hücre mi.
  bool isCell(int r, int c) => !holes.contains((r, c));

  /// Dünya numarası (1–10).
  int get world => (number - 1) ~/ 20 + 1;

  /// Renk başına araç sayısı (HUD "Kalan araçlar" paydası).
  Map<CarColor, int> get carsByColor => {
    for (final color in CarColor.values)
      if (cars.any((c) => c.color == color))
        color: cars.where((c) => c.color == color).length,
  };

  LevelDefinition copyWith({
    int? number,
    int? timeLimitSeconds,
    int? moveLimit,
    bool clearMoveLimit = false,
    Set<LevelFeature>? features,
    int? solutionMoves,
    List<(int, int)>? holes,
  }) => LevelDefinition(
    number: number ?? this.number,
    rows: rows,
    cols: cols,
    cars: cars,
    gates: gates,
    timeLimitSeconds: timeLimitSeconds ?? this.timeLimitSeconds,
    moveLimit: clearMoveLimit ? null : moveLimit ?? this.moveLimit,
    features: features ?? this.features,
    solutionMoves: solutionMoves ?? this.solutionMoves,
    blocks: blocks,
    holes: holes ?? this.holes,
    rule: rule,
  );

  Map<String, dynamic> toJson() => {
    'number': number,
    if (rule != null) 'rule': rule!.toJson(),
    'rows': rows,
    'cols': cols,
    'time': timeLimitSeconds,
    if (moveLimit != null) 'move_limit': moveLimit,
    if (features.isNotEmpty) 'features': [for (final f in features) f.name],
    'solution': solutionMoves,
    if (blocks.isNotEmpty)
      'blocks': [
        for (final (r, c) in blocks) [r, c],
      ],
    if (holes.isNotEmpty)
      'holes': [
        for (final (r, c) in holes) [r, c],
      ],
    'gates': [for (final g in gates) g.toJson()],
    'cars': [for (final c in cars) c.toJson()],
  };

  static CarColor _colorOf(String ch) => switch (ch.toUpperCase()) {
    'R' => CarColor.red,
    'B' => CarColor.blue,
    'Y' => CarColor.yellow,
    'G' => CarColor.green,
    _ => throw FormatException('bilinmeyen araç: $ch'),
  };

  @override
  List<Object?> get props => [
    number,
    rule,
    rows,
    cols,
    cars,
    gates,
    timeLimitSeconds,
    moveLimit,
    features,
    solutionMoves,
    blocks,
    holes,
  ];
}
