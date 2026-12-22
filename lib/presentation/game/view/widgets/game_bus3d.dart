part of '../game_view.dart';

/// Bir otobüsün o anki şeridi (tahta çerçevesi koordinatlarında, baştan
/// kuyruğa) — 2D sürükleme / kayma animasyonu bunu yazar, 3D katman okur.
class _Bus3DFrame {
  _Bus3DFrame(
    this.points,
    this.color, {
    required this.frozen,
    this.shell,
    this.vanish = 0,
  });

  /// 0..1: yerinde kaybolma ilerlemesi (Sihirli Çubuk / Renk Kutusu) —
  /// otobüs önce hafif şişer, sonra yükselip küçülerek kaybolur.
  final double vanish;

  final List<Offset> points;
  final CarColor color;
  final bool frozen;

  /// Kabuk rengi: araç bu renkte sayılır (kabuk soyulana kadar).
  final CarColor? shell;
}

/// 2D oyun mantığı (dokunma, adım, kayma) ile 3D çizim arasındaki köprü.
/// Yılan ressamları her karede şeridi buraya yazar; [_Bus3DLayer] her
/// sahne tikinde bunları flutter_scene düğümlerine çevirir.
typedef _Gate3D = ({Rect rect, CarColor color, GateSide side, bool locked});

abstract final class _Bus3D {
  static final Map<Object, _Bus3DFrame> frames = {};

  /// 3D sahne hazır olunca true: 2D ressamlar gövdeyi çizmeyi bırakır.
  static final ValueNotifier<bool> active = ValueNotifier(false);

  /// 3D başlatılamadı (ya da çok uzun sürdü): 2D yedek çizim görünür.
  static final ValueNotifier<bool> failed = ValueNotifier(false);

  /// 3D hazırlanırken tahta gizli: eski 2D tasarım bir an bile görünmez.
  static bool get hidden =>
      _Bus3DLayerState._supported && !active.value && !failed.value;

  static void put(Object key, _Bus3DFrame f) => frames[key] = f;
  static void remove(Object key) => frames.remove(key);
}

/// Kapanınca kendi anahtarını köprüden siler (çıkan yılanlar için).
class _Bus3DClaim extends StatefulWidget {
  const _Bus3DClaim({required this.id, required this.child});

  final Object id;
  final Widget child;

  @override
  State<_Bus3DClaim> createState() => _Bus3DClaimState();
}

class _Bus3DClaimState extends State<_Bus3DClaim> {
  @override
  void dispose() {
    _Bus3D.remove(widget.id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Bir otobüsün 3D düğüm havuzu: şerit noktası sayısı değiştikçe parçalar
/// görünür / gizli yapılır, dönüşümler her karede güncellenir.
class _BusRig {
  _BusRig(this.root);

  final fs.Node root;
  final List<fs.Node> segments = [];
  final List<fs.Node> tops = [];
  final List<fs.Node> joints = [];
  final List<fs.Node> topJoints = [];
  late final fs.Node smile;
  late final fs.Node windshield;
  late final fs.Node rear;
  late final List<fs.Node> eyes;
  late final List<fs.Node> pupils;
  late final List<fs.Node> glints;

  /// Uç kapakları (köşeleri yuvarlatılmış kare burun): her uçta 2 kutu +
  /// 2 köşe silindiri.
  final List<fs.Node> capBoxes = [];
  final List<fs.Node> capCyls = [];
  late final List<fs.Node> headlights;
  late final List<fs.Node> taillights;
  late final List<fs.Node> wheels;
  CarColor? color;
  CarColor? shell;
  bool frozen = false;

  /// Tek parça yuvarlak gövde ve üst şerit (omurga boyunca süpürülmüş).
  late final fs.Node body;
  late final fs.Node stripe;
  fs.MeshGeometry? bodyGeo;
  fs.MeshGeometry? stripeGeo;
  String? shapeKey;

  /// Rapier ile düşen vekil gövde (açılış): görsel yüksekliği buradan.
  fs.Node? proxy;
  double proxyRest = 0;
}

/// Tahta çerçevesinin üstünde, araçları 3D çizen sahne. Dokunmayı geçirir
/// (IgnorePointer); oyun mantığı 2D katmanda aynen çalışır.
class _Bus3DLayer extends StatefulWidget {
  const _Bus3DLayer({
    required this.width,
    required this.height,
    required this.cell,
    required this.levelKey,
    required this.cells,
    required this.gates,
    this.blocks = const [],
    this.holes = const [],
    super.key,
  });

  final double width;
  final double height;
  final double cell;
  final Object levelKey;

  /// Görünüm tahtadan her yönde bu kadar taşar: perspektifte yakın kenar
  /// kırpılmaz (ölçek ve hizalama aynı kalır).
  static const double pad = BoardCamera.padding;

  /// Dış tepsinin kuyu kenarından taşma payı (px): 20 kenar + 9 dolgu + 2 çizgi.
  static const double tray = 24;

  /// Hücre dikdörtgenleri (çerçeve koordinatları): sahnede çukur karolar.
  final List<Rect> cells;

  /// Kapılar (çerçeve koordinatları): tepsi kenarında renkli bloklar.
  final List<_Gate3D> gates;

  /// Engel hücreleri (çerçeve koordinatları): 3D trafik konisi.
  final List<Rect> blocks;

  /// Tahtadan çıkarılmış kenar hücreleri: beyaz kenarla doldurulur.
  final List<Rect> holes;

  @override
  State<_Bus3DLayer> createState() => _Bus3DLayerState();
}

class _Bus3DLayerState extends State<_Bus3DLayer> {
  static Future<void>? _init;

  late final fs.Scene _scene;
  final Map<Object, _BusRig> _rigs = {};
  bool _ready = false;

  static const double _hh = 0.32; // gövde yarı yüksekliği
  static const double _width = 0.88; // gövde genişliği (hücre)

  @override
  void initState() {
    super.initState();
    unawaited(_build());
  }

  @override
  void dispose() {
    _Bus3D.active.value = false;
    super.dispose();
  }

  /// Flutter GPU (Impeller) yalnız cihazda var; testlerde 2D çizim kalır.
  static bool get _supported =>
      !kIsWeb &&
      !Platform.environment.containsKey('FLUTTER_TEST') &&
      (Platform.isIOS || Platform.isAndroid || Platform.isMacOS);

  Future<void> _build() async {
    if (!_supported) return;
    // Güvenlik: sahne takılırsa tahta sonsuza dek gizli kalmasın.
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && !_Bus3D.active.value) _Bus3D.failed.value = true;
    });
    try {
      _init ??= Future.wait([
        fs.Scene.initializeStaticResources(),
        rp.RapierWorld.ensureInitialized(),
      ]);
      await _init;
      try {
        _sideTex ??= await fs.Texture2D.fromAsset(
          'assets/images/3d/bus_side.png',
        );
      } on Object catch (_) {}
      _scene = fs.Scene();
      _scene
        ..directionalLight = fs.DirectionalLight(
          direction: vm.Vector3(-0.45, -1, -0.8),
          intensity: 3.2,
          castsShadow: true,
        )
        ..exposure = 1.0;
      // Yumuşak pastel stüdyo ışığı (OpenAI ile üretilmiş panorama): oyun
      // görsellerindeki canlı, yumuşak plastik yansımalar için IBL.
      try {
        await _scene.loadEnvironment(
          'assets/images/3d/studio_env.jpg',
          showSkybox: false,
          intensity: 1.0,
          maxWidth: 1024,
        );
      } catch (_) {}
      final world = fsp.PhysicsWorld(
        rp.RapierWorld(gravity: vm.Vector3(0, -14, 0)),
      );
      _scene.root.addComponent(world);
      // Görünmez zemin: açılışta düşen otobüsler buraya oturur.
      _scene.add(
        fs.Node(localTransform: vm.Matrix4.translation(vm.Vector3(0, -0.5, 0)))
          ..addComponent(fsp.RigidBody(type: fsp.BodyType.fixed))
          ..addComponent(
            fsp.Collider(
              shape: fsp.BoxShape(halfExtents: vm.Vector3(50, 0.5, 50)),
            ),
          ),
      );
      _addCells();
      _addBlocks();
      _syncGates();
      if (!mounted) return;
      setState(() => _ready = true);
      _Bus3D.active.value = true;
      _Bus3D.failed.value = false;
    } on Object catch (e) {
      debugPrint('3D başlatılamadı: $e');
      _Bus3D.failed.value = true;
    }
  }

  // --- malzemeler -----------------------------------------------------

  static double _lin(double c) => math.pow(c, 2.2).toDouble();

  static fs.PhysicallyBasedMaterial _mat(
    Color c, {
    double roughness = 0.3,
  }) => fs.PhysicallyBasedMaterial()
    ..baseColorFactor = vm.Vector4(_lin(c.r), _lin(c.g), _lin(c.b), 1)
    ..roughnessFactor = roughness
    ..metallicFactor = 0;

  static final Map<(CarColor, bool, int), fs.PhysicallyBasedMaterial> _mats =
      {};

  /// tone 0: gövde, 1: üst parlak şerit.
  static fs.PhysicallyBasedMaterial _carMat(
    CarColor c, {
    required bool frozen,
    int tone = 0,
  }) => _mats.putIfAbsent((c, frozen, tone), () {
    final (dark, base, light) = _SnakePainter._palette(c, frozen: frozen);
    return _mat(switch (tone) {
      1 => light,
      2 => dark,
      _ => base,
    }, roughness: 0.22);
  });

  /// Otobüs yan dokusu (OpenAI ile üretildi): beyaz zemin, camlar, panel
  /// çizgisi — gövde rengiyle çarpılarak boyanır.
  static fs.Texture2D? _sideTex;
  static final Map<(CarColor, bool), fs.PhysicallyBasedMaterial> _busMats = {};

  static fs.PhysicallyBasedMaterial _busMat(
    CarColor c, {
    required bool frozen,
  }) => _busMats.putIfAbsent((c, frozen), () {
    final (_, base, _) = _SnakePainter._palette(c, frozen: frozen);
    final m = _mat(base, roughness: 0.23);
    final tex = _sideTex;
    if (tex != null) m.baseColorTexture = tex;
    return m;
  });

  /// Kilitli kapıların buz kaplaması.
  static final _ice = _mat(const Color(0xFFB4BCC4), roughness: 0.08)
    ..baseColorFactor.w = 0.9
    ..alphaMode = fs.AlphaMode.blend;
  static final _iceShard = _mat(const Color(0xFFE6EBF0), roughness: 0.05)
    ..baseColorFactor.w = 0.85
    ..alphaMode = fs.AlphaMode.blend;

  static final _rail = _mat(const Color(0xFF40E4FF), roughness: .19);
  static final _glass = _mat(const Color(0xFF132856), roughness: 0.1);
  static final _white = _mat(Colors.white);
  static final _black = _mat(const Color(0xFF0A0A10), roughness: 0.2);
  static final _lamp = _mat(const Color(0xFFFFE27A), roughness: 0.15);
  static final _brake = _mat(const Color(0xFFE5332A), roughness: 0.2);
  static final _tire = _mat(const Color(0xFF16161D), roughness: 0.8);

  static const double _capR = 0.2; // burun köşe yarıçapı

  static final _cube = fs.CuboidGeometry(vm.Vector3(1, 1, 1));
  static final _cyl = fs.CylinderGeometry(
    topRadius: 0.5,
    bottomRadius: 0.5,
    height: 1,
  );
  static final _smile = _sweep(
    [
      for (var i = -5; i <= 5; i++)
        vm.Vector3(.04 * (1 - i * i / 25), 0, i * .022),
    ],
    halfW: .015,
    y0: -.012,
    y1: .012,
    rTop: .009,
    rBottom: .004,
    capR: .012,
  );
  static final _sphere = fs.SphereGeometry(radius: 0.5);

  // --- koordinatlar ---------------------------------------------------

  /// 2D kapı karesinin dışa kaymasından 3D'de geri alınan pay. Şekilli
  /// tahtada kapı, duvar ekseninin (hücre sınırı + kenar + tepsi/2) üstüne
  /// oturur.
  double get _gateBack => widget.holes.isNotEmpty
      ? GameBoardArea._gateOut - _Bus3DLayer.tray / 2
      : GameBoardArea._gateOut - 4;

  vm.Vector3 _world(Offset p, [double y = 0]) => vm.Vector3(
    // Bu kamerada sahnenin +x'i ekranın soluna düşer: ayna çevrilir.
    (widget.width / 2 - p.dx) / widget.cell,
    y,
    (p.dy - widget.height / 2) / widget.cell,
  );

  /// Ortalanmış, Y ekseninde [dir] yönüne dönmüş, ölçeklenmiş dönüşüm.
  static vm.Matrix4 _xf(vm.Vector3 at, vm.Vector3 dir, vm.Vector3 scale) {
    final a = math.atan2(-dir.z, dir.x);
    return vm.Matrix4.translation(at)
      ..rotateY(a)
      ..scaleByVector3(scale);
  }

  /// Tahta hücreleri: üst yüzü y=0'da ince karolar (kenarı koyu, üstü
  /// açık) — otobüslerle aynı kamera, aynı perspektif.
  void _addCells() {
    _addWell();
    final top = _mat(const Color(0xFF223769), roughness: 0.51);
    final rim = _mat(const Color(0xFF4366A0), roughness: 0.49);
    for (final r in widget.cells) {
      final c = _world(r.center);
      final w = r.width / widget.cell;
      final h = r.height / widget.cell;
      _scene
        ..add(
          fs.Node(
            localTransform: vm.Matrix4.translation(
              c + vm.Vector3(0, -0.066, 0),
            ),
            mesh: fs.Mesh(_roundBox(w * .975, .089, h * .975, .215), rim),
          ),
        )
        ..add(
          fs.Node(
            // Yuvarlak köşeli, hafif kabarık karo.
            localTransform: vm.Matrix4.translation(
              c + vm.Vector3(0, -0.041, 0),
            ),
            mesh: fs.Mesh(_roundBox(w * 0.926, 0.10, h * 0.926, 0.194), top),
          ),
        );
    }
  }

  /// Engeller: yuvarlak köşeli gri kaide + üstünde beyaz şeritli turuncu
  /// trafik konisi.
  void _addBlocks() {
    final base = _mat(const Color(0xFF5C6370), roughness: 0.5);
    final baseTop = _mat(const Color(0xFF6E7684), roughness: 0.45);
    final orange = _mat(const Color(0xFFFF7A1A), roughness: 0.3);
    final stripe = _mat(Colors.white, roughness: 0.3);
    final foot = _mat(const Color(0xFFE85F0C), roughness: 0.4);
    void node(vm.Vector3 at, vm.Vector3 size, fs.Geometry g, fs.Material m) =>
        _scene.add(
          fs.Node(
            localTransform: vm.Matrix4.translation(at)..scaleByVector3(size),
            mesh: fs.Mesh(g, m),
          ),
        );
    for (final r in widget.blocks) {
      final c = _world(r.center);
      final s = r.width / widget.cell * 0.86;
      const rr = 0.16;
      // Kaide (yuvarlak köşeli kutu).
      for (final (sx, sz) in [(s - 2 * rr, s), (s, s - 2 * rr)]) {
        node(c + vm.Vector3(0, 0.06, 0), vm.Vector3(sx, 0.12, sz), _cube, base);
      }
      for (final dx in const [-1.0, 1.0]) {
        for (final dz in const [-1.0, 1.0]) {
          node(
            c + vm.Vector3(dx * (s / 2 - rr), 0.06, dz * (s / 2 - rr)),
            vm.Vector3(2 * rr, 0.12, 2 * rr),
            _cyl,
            base,
          );
        }
      }
      node(
        c + vm.Vector3(0, 0.125, 0),
        vm.Vector3(s - 0.1, 0.01, s - 0.1),
        _cube,
        baseTop,
      );
      // Koni: ayak + gövde + iki beyaz şerit.
      node(
        c + vm.Vector3(0, 0.15, 0),
        vm.Vector3(0.44, 0.04, 0.44),
        _cube,
        foot,
      );
      const y0 = 0.17;
      const hgt = 0.95;
      _scene.add(
        fs.Node(
          localTransform: vm.Matrix4.translation(
            c + vm.Vector3(0, y0 + hgt / 2, 0),
          ),
          mesh: fs.Mesh(
            fs.CylinderGeometry(
              topRadius: 0.05,
              bottomRadius: 0.21,
              height: hgt,
            ),
            orange,
          ),
        ),
      );
      for (final (t, bh) in const [(0.3, 0.12), (0.6, 0.1)]) {
        final rad = 0.2 + (0.04 - 0.2) * t + 0.006;
        _scene.add(
          fs.Node(
            localTransform: vm.Matrix4.translation(
              c + vm.Vector3(0, y0 + hgt * t, 0),
            ),
            mesh: fs.Mesh(
              fs.CylinderGeometry(
                topRadius: rad - 0.16 * bh / hgt * 1.0 * 1,
                bottomRadius: rad + 0.16 * bh / hgt,
                height: bh,
              ),
              stripe,
            ),
          ),
        );
      }
    }
  }

  /// Lacivert kuyu tabanı + beyaz kabarık kenar (köşeleri yuvarlak).
  void _addWell() {
    final w = widget.width / widget.cell;
    final h = widget.height / widget.cell;
    final floor = _mat(const Color(0xFF061640), roughness: 0.85);
    final rim = _rail;
    const t = 0.065; // kenar kalınlığı
    const top = 0.035; // kenarın üst yüzü
    const bottom = -0.12;
    const r = 0.075; // köşe yarıçapı
    void box(vm.Vector3 c, vm.Vector3 size, fs.Material m) => _scene.add(
      fs.Node(
        localTransform: vm.Matrix4.translation(c)..scaleByVector3(size),
        mesh: fs.Mesh(_cube, m),
      ),
    );
    if (widget.holes.isNotEmpty) return _addShapedWell(t, top, bottom);
    _addTray(w, h);
    box(vm.Vector3(0, bottom - 0.02, 0), vm.Vector3(w - t, 0.04, h - t), floor);
    const hy = top - bottom;
    const cy = (top + bottom) / 2;
    box(vm.Vector3(0, cy, -h / 2 + t / 2), vm.Vector3(w - 2 * r, hy, t), rim);
    box(vm.Vector3(0, cy, h / 2 - t / 2), vm.Vector3(w - 2 * r, hy, t), rim);
    box(vm.Vector3(-w / 2 + t / 2, cy, 0), vm.Vector3(t, hy, h - 2 * r), rim);
    box(vm.Vector3(w / 2 - t / 2, cy, 0), vm.Vector3(t, hy, h - 2 * r), rim);
    for (final sx in const [-1.0, 1.0]) {
      for (final sz in const [-1.0, 1.0]) {
        _scene.add(
          fs.Node(
            localTransform: vm.Matrix4.translation(
              vm.Vector3(sx * (w / 2 - r), cy, sz * (h / 2 - r)),
            )..scaleByVector3(vm.Vector3(2 * r, hy, 2 * r)),
            mesh: fs.Mesh(_cyl, rim),
          ),
        );
      }
    }
  }

  /// Dikdörtgen olmayan tahta: kuyu tabanı, beyaz kenar ve tepsi hücrelerin
  /// şeklini izler (girinti yerinde arka plan görünür).
  void _addShapedWell(double t, double top, double bottom) {
    final floor = _mat(const Color(0xFF061640), roughness: 0.85);
    final trayTop = _mat(const Color(0xFFF4F7FF), roughness: 0.27);
    final trayBase = _mat(const Color(0xFF929ED8), roughness: 0.8);
    final cell = widget.cell;
    final cells = widget.cells;
    if (cells.isEmpty) return;
    final pitch = cells.length > 1
        ? cells
              .map((r) => (r.left - cells.first.left).abs())
              .where((d) => d > 1)
              .fold<double>(double.infinity, math.min)
        : cell;
    final gap = pitch.isFinite ? pitch - cells.first.width : 4.0;
    (int, int) key(Offset c) =>
        ((c.dx / pitch).round(), (c.dy / pitch).round());
    final set = {for (final r in cells) key(r.center)};
    // Kuyu kenarının hücre dışına taşma payı (dikdörtgen tahtadaki gibi).
    final e = GameBoardArea._inset - gap / 2;
    final trayE = e + _Bus3DLayer.tray;
    void box(Rect r, double y0, double y1, fs.Material m) {
      final c = _world(r.center);
      _scene.add(
        fs.Node(
          localTransform:
              vm.Matrix4.translation(vm.Vector3(c.x, (y0 + y1) / 2, c.z))
                ..scaleByVector3(
                  vm.Vector3(r.width / cell, y1 - y0, r.height / cell),
                ),
          mesh: fs.Mesh(_cube, m),
        ),
      );
    }

    for (final r in cells) {
      final (i, j) = key(r.center);
      final l = !set.contains((i - 1, j));
      final rt = !set.contains((i + 1, j));
      final tp = !set.contains((i, j - 1));
      final bt = !set.contains((i, j + 1));
      Rect grow(double d) => Rect.fromLTRB(
        r.left - gap / 2 - (l ? d : 0),
        r.top - gap / 2 - (tp ? d : 0),
        r.right + gap / 2 + (rt ? d : 0),
        r.bottom + gap / 2 + (bt ? d : 0),
      );
      final f = grow(e);
      box(f, -0.45, -0.17, trayTop);
      box(f, bottom - 0.04, bottom, floor);
    }
    _addRoundWall(
      set: set,
      pitch: pitch,
      origin: cells.first.center - Offset(0, 0),
      originKey: key(cells.first.center),
      inner: e,
      outer: trayE,
      top: trayTop,
      base: trayBase,
    );
  }

  /// Şekilli tahtanın beyaz duvarı: hücre bölgesinin dış çizgisi boyunca tek
  /// parça, üstü yuvarlak, köşeleri kavisli süpürme. Kapı önlerinde duvar
  /// açılır ve yuvarlak uçla biter.
  void _addRoundWall({
    required Set<(int, int)> set,
    required double pitch,
    required Offset origin,
    required (int, int) originKey,
    required double inner,
    required double outer,
    required fs.Material top,
    required fs.Material base,
  }) {
    // Izgara köşesi (i, j) → ekran pikseli (hücre sınırları).
    final (oi, oj) = originKey;
    Offset gp(int i, int j) => Offset(
      origin.dx + (i - oi - 0.5) * pitch,
      origin.dy + (j - oj - 0.5) * pitch,
    );
    // Sınır kenarları (saat yönünde, bölge sağda kalacak şekilde değil —
    // yalnız zincirleme için yönlü): her hücrenin dolu olmayan yanı.
    final next = <(int, int), (int, int)>{};
    for (final (i, j) in set) {
      if (!set.contains((i, j - 1))) next[(i, j)] = (i + 1, j);
      if (!set.contains((i + 1, j))) next[(i + 1, j)] = (i + 1, j + 1);
      if (!set.contains((i, j + 1))) next[(i + 1, j + 1)] = (i, j + 1);
      if (!set.contains((i - 1, j))) next[(i, j + 1)] = (i, j);
    }
    final halfPx = (outer - inner) / 2;
    final mid = inner + halfPx; // duvar ekseninin hücre sınırından uzaklığı
    final seen = <(int, int)>{};
    for (final startKey in next.keys.toList()) {
      if (seen.contains(startKey)) continue;
      // Döngüdeki köşe noktaları (yalnız yön değişen köşeler).
      final pts = <(int, int)>[];
      var cur = startKey;
      while (!seen.contains(cur)) {
        seen.add(cur);
        pts.add(cur);
        final n = next[cur];
        if (n == null) break;
        cur = n;
      }
      final corners = <Offset>[];
      for (var k = 0; k < pts.length; k++) {
        final a = pts[(k - 1 + pts.length) % pts.length];
        final b = pts[k];
        final c = pts[(k + 1) % pts.length];
        final d1 = (b.$1 - a.$1, b.$2 - a.$2);
        final d2 = (c.$1 - b.$1, c.$2 - b.$2);
        if (d1 == d2) continue;
        // Dışa normal: ilerleme yönünün solu (bölge sağda).
        Offset nrm((int, int) d) => Offset(d.$2.toDouble(), -d.$1.toDouble());
        corners.add(gp(b.$1, b.$2) + (nrm(d1) + nrm(d2)) * mid);
      }
      if (corners.length < 4) continue;
      // Köşeleri kavisle: yoğun nokta dizisi.
      final dense = <Offset>[];
      final rad = halfPx * 1.36;
      for (var k = 0; k < corners.length; k++) {
        final a = corners[(k - 1 + corners.length) % corners.length];
        final b = corners[k];
        final c = corners[(k + 1) % corners.length];
        final din = b - a;
        final dout = c - b;
        final rr = math.min(
          rad,
          math.min(din.distance, dout.distance) / 2 - 0.5,
        );
        final u1 = din / din.distance;
        final u2 = dout / dout.distance;
        final p0 = b - u1 * rr;
        final p1 = b + u2 * rr;
        const steps = 6;
        for (var q = 0; q <= steps; q++) {
          final t = q / steps;
          // İkinci derece Bezier: köşeye teğet yumuşak kavis.
          final m1 = Offset.lerp(p0, b, t)!;
          final m2 = Offset.lerp(b, p1, t)!;
          dense.add(Offset.lerp(m1, m2, t)!);
        }
        // Kenar boyunca ara noktalar (kapı kesimi için).
        final p2 =
            c -
            u2 *
                math.min(
                  rad,
                  math.min(
                            dout.distance,
                            (corners[(k + 2) % corners.length] - c).distance,
                          ) /
                          2 -
                      0.5,
                );
        final len = (p2 - p1).distance;
        final segs = math.max(1, (len / (pitch / 3)).ceil());
        for (var q = 1; q < segs; q++) {
          dense.add(Offset.lerp(p1, p2, q / segs)!);
        }
      }
      // Kapı önlerinde duvar açılır.
      bool atGate(Offset p) => widget.gates.any((g) {
        final out = switch (g.side) {
          GateSide.left => const Offset(-1, 0),
          GateSide.right => const Offset(1, 0),
          GateSide.top => const Offset(0, -1),
          GateSide.bottom => const Offset(0, 1),
        };
        final r = Rect.fromCenter(
          center: g.rect.center - out * _gateBack,
          width: g.side.axis == CarAxis.horizontal
              ? _Bus3DLayer.tray
              : g.rect.width,
          height: g.side.axis == CarAxis.horizontal
              ? g.rect.height
              : _Bus3DLayer.tray,
        );
        return r.contains(p);
      });
      final flags = [for (final p in dense) atGate(p)];
      // Kapı kenarı: iki nokta arasında sınırı ikiye bölerek bul (duvar
      // kapıya tam bitişik, boşluksuz biter).
      Offset edge(Offset inside, Offset outside) {
        var a = inside, b = outside;
        for (var k = 0; k < 14; k++) {
          final m = Offset.lerp(a, b, 0.5)!;
          if (atGate(m)) {
            b = m;
          } else {
            a = m;
          }
        }
        return a;
      }

      final runs = <List<Offset>>[];
      if (!flags.contains(true)) {
        // Kapalı döngü: dikiş yerinde üst üste bin, uçlar düz kalsın.
        runs.add([...dense, dense[0], dense[1]]);
      } else {
        final n = dense.length;
        final s0 = flags.indexOf(true);
        var run = <Offset>[];
        for (var q = 1; q <= n; q++) {
          final idx = (s0 + q) % n;
          final prev = (idx - 1 + n) % n;
          if (flags[idx]) {
            if (!flags[prev] && run.isNotEmpty) {
              run.add(edge(dense[prev], dense[idx]));
            }
            if (run.length > 1) runs.add(run);
            run = <Offset>[];
          } else {
            if (flags[prev]) run.add(edge(dense[idx], dense[prev]));
            run.add(dense[idx]);
          }
        }
        if (run.length > 1) runs.add(run);
      }
      final hw = halfPx / widget.cell;
      final closed = !flags.contains(true);
      for (final run in runs) {
        final path = [for (final p in run) _world(p)];
        // İç kenar, boş hücrelere bakan tarafta duvarı izler.
        final rail = <vm.Vector3>[];
        for (var i = 0; i < path.length; i++) {
          final tangent =
              (path[math.min(path.length - 1, i + 1)] -
                    path[math.max(0, i - 1)])
                ..normalize();
          rail.add(path[i] + vm.Vector3(tangent.z, 0, -tangent.x) * hw);
        }
        _scene.add(
          fs.Node(
            mesh: fs.Mesh(
              _sweep(
                rail,
                halfW: .037,
                y0: -.09,
                y1: .055,
                rTop: .032,
                rBottom: .01,
                capR: .012,
              ),
              _rail,
            ),
          ),
        );
        for (final (y0, y1, m, rT) in [
          (-0.45, 0.14, top, hw * 0.64),
          (-0.75, -0.45, base, 0.0),
        ]) {
          _scene.add(
            fs.Node(
              mesh: fs.Mesh(
                _sweep(
                  path,
                  halfW: hw,
                  y0: y0,
                  y1: y1,
                  rTop: rT,
                  rBottom: 0.001,
                  capR: 0.001,
                ),
                m,
              ),
            ),
          );
        }
      }
    }
  }

  /// Dış tepsi: yuvarlak köşeli beyaz levha + altında gri mavi kaide.
  /// Kuyuyla aynı perspektifte olduğu için kenarlar her yönde eşit görünür.
  void _addTray(double w, double h) {
    final m = 2 * _Bus3DLayer.tray / widget.cell;
    final tw = w + m;
    final th = h + m;
    final r = math.min(44 / widget.cell, math.min(tw, th) / 2);
    void slab(double y0, double y1, double dz, fs.Material mat) {
      final cy = (y0 + y1) / 2;
      final hy = y1 - y0;
      void box(double sx, double sz) => _scene.add(
        fs.Node(
          localTransform: vm.Matrix4.translation(vm.Vector3(0, cy, dz))
            ..scaleByVector3(vm.Vector3(sx, hy, sz)),
          mesh: fs.Mesh(_cube, mat),
        ),
      );
      box(tw - 2 * r, th);
      box(tw, th - 2 * r);
      for (final sx in const [-1.0, 1.0]) {
        for (final sz in const [-1.0, 1.0]) {
          _scene.add(
            fs.Node(
              localTransform: vm.Matrix4.translation(
                vm.Vector3(sx * (tw / 2 - r), cy, dz + sz * (th / 2 - r)),
              )..scaleByVector3(vm.Vector3(2 * r, hy, 2 * r)),
              mesh: fs.Mesh(_cyl, mat),
            ),
          );
        }
      }
    }

    slab(-0.75, -0.45, 0.12, _mat(const Color(0xFF929ED8), roughness: 0.8));
    slab(-0.45, -0.17, 0, _mat(const Color(0xFFF4F7FF), roughness: 0.27));
  }

  final List<fs.Node> _gateNodes = [];
  List<_Gate3D>? _gatesShown;

  @override
  void didUpdateWidget(_Bus3DLayer old) {
    super.didUpdateWidget(old);
    if (_ready) _syncGates();
  }

  /// Kapı blokları: renkli kutu + dışarıyı gösteren beyaz ok (kilitliyse
  /// koyu kilit plakası). Kilit durumu değişince yeniden kurulur.
  void _syncGates() {
    final gates = widget.gates;
    final shown = _gatesShown;
    if (shown != null && listEquals(shown, gates)) return;
    _gatesShown = gates;
    for (final n in _gateNodes) {
      _scene.remove(n);
    }
    _gateNodes.clear();
    void add(fs.Node n) {
      _scene.add(n);
      _gateNodes.add(n);
    }

    const top = 0.22;
    const bottom = -0.12;
    for (final g in gates) {
      // Dış yön (dünyada): kapının tahtadan uzaklaşan tarafı.
      final out = switch (g.side) {
        GateSide.left => const Offset(-1, 0),
        GateSide.right => const Offset(1, 0),
        GateSide.top => const Offset(0, -1),
        GateSide.bottom => const Offset(0, 1),
      };
      // 3D'de kapı beyaz kenarın üstüne oturur (2D'deki dış kaymayı geri al).
      final c = _world(g.rect.center - out * _gateBack);
      // Şekilli tahtada kapı duvarla aynı kalınlıkta ve aynı hizada.
      final shaped = widget.holes.isNotEmpty;
      final across = g.side.axis == CarAxis.horizontal;
      final w =
          (shaped && across ? _Bus3DLayer.tray : g.rect.width) / widget.cell;
      final h =
          (shaped && !across ? _Bus3DLayer.tray : g.rect.height) / widget.cell;
      final body = _carMat(g.color, frozen: false);
      final edge = _carMat(g.color, frozen: false, tone: 2);
      for (final (lo, hi, scale, material) in [
        (bottom, top - 0.085, 1.0, edge),
        (bottom + 0.115, top, 0.96, body),
      ]) {
        add(
          fs.Node(
            localTransform: vm.Matrix4.translation(
              vm.Vector3(c.x, (lo + hi) / 2, c.z),
            ),
            mesh: fs.Mesh(
              _roundBox(w * scale, hi - lo, h * scale, 0.15),
              material,
            ),
          ),
        );
      }
      final d = (_world(g.rect.center + out) - _world(g.rect.center))
        ..y = 0
        ..normalize();
      final sd = vm.Vector3(-d.z, 0, d.x);
      final y = top + 0.01;
      if (g.locked) {
        // Buz katmanı: kapıyı saran yarı saydam buz bloğu + üstte kristaller
        // — kilitli olduğu ilk bakışta okunsun.
        add(
          fs.Node(
            localTransform: vm.Matrix4.translation(
              vm.Vector3(c.x, (top + 0.1 + bottom) / 2, c.z),
            )..scaleByVector3(vm.Vector3(w + 0.1, top + 0.1 - bottom, h + 0.1)),
            mesh: fs.Mesh(_cube, _ice),
          ),
        );
        final iy = top + 0.1;
        final along = vm.Vector3(d.z.abs(), 0, d.x.abs());
        final span = math.max(w, h) / 2 - 0.12;
        for (final (t, k, s) in const [
          (-0.8, 1.0, 0.16),
          (-0.35, -1.0, 0.22),
          (0.4, 1.0, 0.18),
          (0.85, -1.0, 0.13),
        ]) {
          final at =
              vm.Vector3(c.x, iy, c.z) + along * (span * t) + d * (0.12 * k);
          add(
            fs.Node(
              localTransform: _xf(
                at,
                (d * k + along * 0.6)..normalize(),
                vm.Vector3(s * 0.5, s, s * 0.5),
              ),
              mesh: fs.Mesh(_cube, _iceShard),
            ),
          );
        }
        continue;
      }
      final tip = vm.Vector3(c.x, y, c.z) + d * 0.1;
      for (final k in const [-1.0, 1.0]) {
        final dir = (d + sd * k)..normalize();
        for (final (height, length, width, material) in [
          (0.0, 0.35, 0.14, edge),
          (0.026, 0.31, 0.095, _white),
        ]) {
          add(
            fs.Node(
              localTransform: _xf(
                tip - dir * 0.123 + vm.Vector3(0, height, 0),
                dir,
                vm.Vector3.all(1),
              ),
              mesh: fs.Mesh(_roundBox(length, 0.038, width, 0.045), material),
            ),
          );
        }
      }
    }
  }

  // --- otobüs düğümleri -------------------------------------------------

  _BusRig _rig(Object key, _Bus3DFrame f) {
    final existing = _rigs[key];
    if (existing != null) {
      if (existing.color != f.color ||
          existing.shell != f.shell ||
          existing.frozen != f.frozen) {
        _paint(existing, f);
      }
      return existing;
    }
    final rig = _BusRig(fs.Node(name: '$key'));
    fs.Node part(fs.Geometry g, fs.Material m) {
      final n = fs.Node(mesh: fs.Mesh(g, m));
      rig.root.add(n);
      return n;
    }

    rig
      ..body = (fs.Node()..name = 'body')
      ..stripe = (fs.Node()..name = 'stripe');
    rig.root
      ..add(rig.body)
      ..add(rig.stripe);
    rig
      ..smile = part(_smile, _glass)
      ..windshield = part(_roundBox(.365, .078, .63, .166), _glass)
      ..rear = part(_roundBox(.184, .071, .49, .088), _glass)
      ..eyes = [part(_sphere, _white), part(_sphere, _white)]
      ..glints = [part(_sphere, _white), part(_sphere, _white)]
      ..pupils = [part(_sphere, _black), part(_sphere, _black)]
      ..headlights = [part(_sphere, _lamp), part(_sphere, _lamp)]
      ..taillights = [part(_sphere, _brake), part(_sphere, _brake)]
      ..wheels = [for (var i = 0; i < 4; i++) part(_cyl, _tire)];
    _scene.add(rig.root);
    _rigs[key] = rig;
    _paint(rig, f);
    return rig;
  }

  /// Kabuklu araç: gövde kabuk renginde (oyun mantığı bu rengi sayar),
  /// üst şerit içteki asıl renkte (2D'deki iç tüp gibi).
  fs.Material _toneMat(_BusRig rig, int tone) {
    final shell = rig.shell;
    if (shell == null) {
      return tone == 0
          ? _busMat(rig.color!, frozen: rig.frozen)
          : _carMat(rig.color!, frozen: rig.frozen, tone: tone);
    }
    return tone == 0
        ? _busMat(shell, frozen: rig.frozen)
        : _carMat(rig.color!, frozen: rig.frozen);
  }

  void _paint(_BusRig rig, _Bus3DFrame f) {
    rig
      ..color = f.color
      ..shell = f.shell
      ..frozen = f.frozen;
    final body = _toneMat(rig, 0);
    final top = _toneMat(rig, 1);
    final bg = rig.bodyGeo;
    if (bg != null) rig.body.mesh = fs.Mesh(bg, body);
    final sg = rig.stripeGeo;
    if (sg != null) rig.stripe.mesh = fs.Mesh(sg, top);
    for (final n in rig.segments) {
      n.mesh = fs.Mesh(_cube, body);
    }
    for (final n in rig.joints) {
      n.mesh = fs.Mesh(_cyl, body);
    }
    for (final n in rig.capBoxes) {
      n.mesh = fs.Mesh(_cube, body);
    }
    for (final n in rig.capCyls) {
      n.mesh = fs.Mesh(_cyl, body);
    }
    for (final n in rig.tops) {
      n.mesh = fs.Mesh(_cube, top);
    }
    for (final n in rig.topJoints) {
      n.mesh = fs.Mesh(_cyl, top);
    }
  }

  /// Gövde + üst şerit mesh'lerini omurga değiştiyse yeniden üretir.
  void _shape(
    _BusRig rig,
    List<vm.Vector3> pts,
    vm.Vector3 fwd,
    vm.Vector3 back,
    double lift,
  ) {
    final key =
        [
          for (final p in pts)
            '${p.x.toStringAsFixed(3)},${p.z.toStringAsFixed(3)}',
        ].join(';') +
        '|${lift.toStringAsFixed(3)}|${rig.shell != null}';
    if (rig.shapeKey == key) return;
    rig.shapeKey = key;
    final ground = [for (final p in pts) vm.Vector3(p.x, lift, p.z)];
    final path = _spine(ground, fwd, back, 0.4);
    rig.bodyGeo = _sweep(
      path,
      halfW: _width / 2,
      y0: lift + 0.03,
      y1: lift + 2 * _hh,
      rTop: 0.195,
      rBottom: 0.105,
      capR: _capR,
    );
    // Çift renkli araçlarda iç rengi görünür tut.
    if (rig.shell == null) {
      rig.stripe.visible = pts.length > 1;
      rig.stripeGeo = _roundBox(.194, .074, .354, .075);
      rig.stripe.localTransform = _xf(
        ground.last - back * .28 + vm.Vector3(0, 2 * _hh + .018, 0),
        back,
        vm.Vector3.all(1),
      );
    } else {
      rig.stripe.visible = true;
      rig.stripe.localTransform = vm.Matrix4.identity();
      final inner = _spine(ground, fwd, back, 0.3);
      rig.stripeGeo = _sweep(
        inner,
        halfW: 0.16,
        y0: lift + 2 * _hh - 0.05,
        y1: lift + 2 * _hh + 0.008,
        rTop: 0.048,
        rBottom: 0.003,
        capR: 0.12,
      );
    }
    rig.body.mesh = fs.Mesh(rig.bodyGeo!, _toneMat(rig, 0));
    rig.stripe.mesh = fs.Mesh(rig.stripeGeo!, _toneMat(rig, 1));
  }

  /// Uçları [reach] kadar uzatılmış, iç köşeleri kavisli, sık örneklenmiş
  /// omurga (XZ düzleminde).
  static List<vm.Vector3> _spine(
    List<vm.Vector3> pts,
    vm.Vector3 fwd,
    vm.Vector3 back,
    double reach,
  ) {
    final raw = <vm.Vector3>[
      pts.first + fwd * reach,
      ...pts,
      pts.last + back * reach,
    ];
    // Ardışık çakışan noktaları at.
    final clean = <vm.Vector3>[raw.first];
    for (final p in raw.skip(1)) {
      if ((p - clean.last).length > 1e-4) clean.add(p);
    }
    // İç köşelere yay (fillet).
    const rc = 0.47;
    final filleted = <vm.Vector3>[clean.first];
    for (var i = 1; i < clean.length - 1; i++) {
      final p = clean[i];
      final a = clean[i - 1] - p;
      final b = clean[i + 1] - p;
      final la = a.length;
      final lb = b.length;
      final da = a / la;
      final db = b / lb;
      final cos = da.dot(db).clamp(-1.0, 1.0);
      if (cos < -0.999) {
        filleted.add(p);
        continue;
      }
      final r = math.min(rc, math.min(la, lb) * 0.5);
      final p0 = p + da * r;
      final p1 = p + db * r;
      const n = 8;
      for (var k = 0; k <= n; k++) {
        final t = k / n;
        // Kuadratik Bézier: köşe noktası kontrol noktası.
        final q =
            p0 * ((1 - t) * (1 - t)) + p * (2 * (1 - t) * t) + p1 * (t * t);
        filleted.add(q);
      }
    }
    filleted.add(clean.last);
    // Yay uzunluğuna göre eşit aralıklı kesitler. Kısa Bézier
    // parçalarında örnekleme yoğunluğu aniden değişmez.
    final out = <vm.Vector3>[filleted.first];
    const spacing = 0.05;
    var remaining = spacing;
    for (var i = 1; i < filleted.length; i++) {
      final a = filleted[i - 1];
      final delta = filleted[i] - a;
      final length = delta.length;
      if (length < 1e-7) continue;
      while (remaining < length) {
        out.add(a + delta * (remaining / length));
        remaining += spacing;
      }
      remaining -= length;
    }
    if (out.length > 1 && (out.last - filleted.last).length < 0.015) {
      out.removeLast();
    }
    out.add(filleted.last);
    return out;
  }

  /// Yuvarlak köşeli dikdörtgen kesiti [path] boyunca süpürür; uçlarda
  /// plan görünüşünde [capR] yarıçaplı yuvarlak burun ve kapak.
  /// Yuvarlak kenarlı kutu (merkez orijinde; ölçeklenmeden kullanılır ki
  /// köşe yarıçapı bozulmasın). Aynı ölçüler önbellekten gelir.
  static final Map<(int, int, int, int), fs.MeshGeometry> _rbCache = {};
  static fs.MeshGeometry _roundBox(double sx, double sy, double sz, double r) {
    int q(double v) => (v * 1000).round();
    return _rbCache.putIfAbsent((q(sx), q(sy), q(sz), q(r)), () {
      final rr = math.min(r, math.min(sx, sz) / 2 - 0.001);
      final ry = math.min(rr, sy / 2 - 0.001);
      final ds = <double>[];
      for (final f in const [0.0, 0.08, 0.25, 0.5, 0.75, 1.0]) {
        ds.add(rr * f);
      }
      final mid = sx - 2 * rr;
      for (var k = 1; k < 4; k++) {
        ds.add(rr + mid * k / 4);
      }
      for (final f in const [1.0, 0.75, 0.5, 0.25, 0.08, 0.0]) {
        ds.add(sx - rr * f);
      }
      final path = [for (final d in ds) vm.Vector3(d - sx / 2, 0, 0)];
      return _sweep(
        path,
        halfW: sz / 2,
        y0: -sy / 2,
        y1: sy / 2,
        rTop: ry,
        rBottom: ry * 0.5,
        capR: rr,
      );
    });
  }

  static fs.MeshGeometry _sweep(
    List<vm.Vector3> path, {
    required double halfW,
    required double y0,
    required double y1,
    required double rTop,
    required double rBottom,
    required double capR,
  }) {
    // Kesit (x: yan, y: yukarı) ve normalleri, saat yönünün tersine.
    final prof = <(double, double, double, double)>[];
    void arc(double cx, double cy, double r, double a0, double a1) {
      const n = 6;
      for (var k = 0; k <= n; k++) {
        final a = a0 + (a1 - a0) * k / n;
        final nx = math.cos(a);
        final ny = math.sin(a);
        prof.add((cx + r * nx, cy + r * ny, nx, ny));
      }
    }

    arc(halfW - rBottom, y0 + rBottom, rBottom, -math.pi / 2, 0);
    arc(halfW - rTop, y1 - rTop, rTop, 0, math.pi / 2);
    arc(-halfW + rTop, y1 - rTop, rTop, math.pi / 2, math.pi);
    arc(-halfW + rBottom, y0 + rBottom, rBottom, math.pi, 1.5 * math.pi);

    final m = prof.length;
    final n = path.length;
    final cum = <double>[0];
    for (var i = 1; i < n; i++) {
      cum.add(cum.last + (path[i] - path[i - 1]).length);
    }
    final total = cum.last;
    final pos = <double>[];
    final nor = <double>[];
    final uv = <double>[];
    final idx = <int>[];
    final up = vm.Vector3(0, 1, 0);
    final rings = <List<vm.Vector3>>[];
    final tangents = <vm.Vector3>[];
    for (var i = 0; i < n; i++) {
      final t = (path[math.min(n - 1, i + 1)] - path[math.max(0, i - 1)])
        ..normalize();
      tangents.add(t);
      final side = vm.Vector3(-t.z, 0, t.x);
      final s = cum[i];
      final e = math.min(s, total - s);
      final atStart = s < total - s;
      final endDir = atStart ? -t : t;
      final u = e < capR ? (capR - e) / capR : 0.0;
      final round = math.sqrt(math.max(0, 1 - u * u));
      final limit = (halfW - capR) + capR * round;
      final phi = math.asin(u.clamp(0.0, 1.0));
      final ring = <vm.Vector3>[];
      for (final (x, y, nx, ny) in prof) {
        final over = x.abs() > halfW - capR;
        final xc = x.sign * math.min(x.abs(), limit);
        final p = path[i] + side * xc + vm.Vector3(0, y - path[i].y, 0);
        ring.add(p);
        var normal = side * nx + up * ny;
        if (over && u > 0) {
          normal =
              side * (nx * math.cos(phi)) +
              endDir * (nx.abs() * math.sin(phi)) +
              up * ny;
        }
        normal.normalize();
        pos.addAll([p.x, p.y, p.z]);
        nor.addAll([normal.x, normal.y, normal.z]);
        // Doku: x = yol boyunca (her 0.53 birimde bir tekrar), y = yanda
        // yukarıdan aşağı; tavan dokunun düz üst bandından okunur.
        final ty = ny > 0.7 ? 0.03 : 1 - ((y - y0) / (y1 - y0)).clamp(0.0, 1.0);
        uv.addAll([s / 0.53, ty]);
      }
      rings.add(ring);
    }
    for (var i = 0; i < n - 1; i++) {
      for (var k = 0; k < m; k++) {
        final k1 = (k + 1) % m;
        final a = i * m + k;
        final b = i * m + k1;
        final c = (i + 1) * m + k1;
        final d = (i + 1) * m + k;
        idx.addAll([a, c, b, a, d, c]);
      }
    }
    // Uç kapakları.
    for (final atEnd in [false, true]) {
      final ring = rings[atEnd ? n - 1 : 0];
      final dir = atEnd ? tangents[n - 1] : -tangents[0];
      final base = pos.length ~/ 3;
      var cx = 0.0, cy = 0.0, cz = 0.0;
      for (final p in ring) {
        cx += p.x;
        cy += p.y;
        cz += p.z;
      }
      pos.addAll([cx / m, cy / m, cz / m]);
      nor.addAll([dir.x, dir.y, dir.z]);
      uv.addAll([0.5, 0.03]);
      for (final p in ring) {
        pos.addAll([p.x, p.y, p.z]);
        nor.addAll([dir.x, dir.y, dir.z]);
        uv.addAll([0.5, 0.03]);
      }
      for (var k = 0; k < m; k++) {
        final k1 = (k + 1) % m;
        if (atEnd) {
          idx.addAll([base, base + 1 + k, base + 1 + k1]);
        } else {
          idx.addAll([base, base + 1 + k1, base + 1 + k]);
        }
      }
    }
    return fs.MeshGeometry.fromArrays(
      positions: Float32List.fromList(pos),
      normals: Float32List.fromList(nor),
      texCoords: Float32List.fromList(uv),
      indices: idx,
    );
  }

  static vm.Vector3 _endDirection(List<vm.Vector3> pts, int end, int step) {
    var remaining = 0.5;
    var sample = pts[end];
    for (var i = end + step; i >= 0 && i < pts.length; i += step) {
      final delta = pts[i] - sample;
      final length = delta.length;
      if (length >= remaining) {
        sample = sample + delta * (remaining / length);
        break;
      }
      remaining -= length;
      sample = pts[i];
    }
    final direction = pts[end] - sample;
    return direction.length > 1e-6
        ? direction.normalized()
        : vm.Vector3(0, 0, -step.toDouble());
  }

  void _pose(_BusRig rig, _Bus3DFrame f, double lift, int seed) {
    final pts = [for (final p in f.points) _world(p, _hh + lift)];
    if (pts.isEmpty) {
      rig.root.visible = false;
      return;
    }
    rig.root.visible = true;
    final head = pts.first;
    final tail = pts.last;
    // Kısa uç parçası köşeye girerken yönü aniden 90° çevirmesin.
    // Yarım hücre boyunca gövdeyi izleyerek iki uçta da teğeti yaklaştır.
    final fwd = _endDirection(pts, 0, 1);
    final back = _endDirection(pts, pts.length - 1, -1);
    final multi = pts.length > 1;
    _shape(rig, pts, fwd, back, lift);

    final side = vm.Vector3(-fwd.z, 0, fwd.x);
    final up = vm.Vector3(0, _hh, 0);
    // Gözler: her otobüs kendi ritminde sağa sola bakar (uçlarda bir süre
    // bekler), ara sıra öne bakar ve göz kırpar.
    final ph = (seed % 1000) / 1000 * 2 * math.pi;
    final speed = 0.55 + (seed % 7) * 0.06;
    final lookX = (1.8 * math.sin(_t * speed + ph)).clamp(-1.0, 1.0);
    final lookY = (1.5 * math.sin(_t * speed * 0.37 + ph * 1.7)).clamp(
      -1.0,
      1.0,
    );
    final period = 2.4 + (seed % 5) * 0.4;
    final bt = (_t + ph) % period;
    final blink = bt < 0.22 ? 0.08 + 0.92 * ((bt - 0.11).abs() / 0.11) : 1.0;
    // Ön cam: burnun üstünde geniş koyu şerit; gözler camın içinde.
    rig.windshield.localTransform = _xf(
      head + fwd * 0.056 + up + vm.Vector3(0, 0.006, 0),
      fwd,
      vm.Vector3.all(1),
    );
    rig.smile.localTransform = _xf(
      head + fwd * .286 + up + vm.Vector3(0, .008, 0),
      fwd,
      vm.Vector3.all(1),
    );
    for (var s = 0; s < 2; s++) {
      final k = s == 0 ? -1.0 : 1.0;
      final eye =
          head +
          fwd * 0.059 +
          side * (0.137 * k) +
          up +
          vm.Vector3(0, 0.049, 0);
      // Kırpma ileri eksende: tepeden bakan kamerada göz yukarıdan aşağı
      // kapanıyormuş gibi görünür.
      rig.eyes[s].localTransform = _xf(
        eye,
        fwd,
        vm.Vector3(0.24 * blink, 0.135, 0.25),
      );
      final pupil =
          eye +
          fwd * ((0.025 + 0.016 * lookY) * blink) +
          side * (0.035 * lookX) +
          vm.Vector3(0, 0.057, 0);
      rig.pupils[s].visible = rig.glints[s].visible = blink > 0.35;
      rig.pupils[s].localTransform = _xf(
        pupil,
        fwd,
        vm.Vector3(0.135 * blink, 0.083, 0.137),
      );
      rig.glints[s].localTransform = vm.Matrix4.translation(
        pupil + vm.Vector3(-0.019, 0.038, -0.015),
      )..scaleByVector3(vm.Vector3.all(0.039));
      // Farlar: ön köşelerde sarı; arkada kırmızı stop lambaları.
      rig.headlights[s].localTransform = vm.Matrix4.translation(
        head + fwd * 0.325 + side * (0.248 * k) + up * 0.93,
      )..scaleByVector3(vm.Vector3.all(0.135));
      final bs = vm.Vector3(-back.z, 0, back.x);
      rig.taillights[s].visible = multi;
      rig.taillights[s].localTransform = vm.Matrix4.translation(
        tail + back * 0.34 + bs * (0.25 * k) + up * 0.92,
      )..scaleByVector3(vm.Vector3.all(0.132));
    }
    rig.rear.visible = multi;
    rig.rear.localTransform = _xf(
      tail + back * 0.24 + up + vm.Vector3(0, 0.006, 0),
      back,
      vm.Vector3.all(1),
    );
    // Tekerlekler: ön ve arka uçta iki yanda (eğik kamerada yandan görünür).
    for (var w = 0; w < 4; w++) {
      final atHead = w < 2;
      final p = atHead ? head - fwd * 0.08 : tail - back * 0.08;
      final d = atHead ? fwd : back;
      final sd = vm.Vector3(-d.z, 0, d.x) * (w.isEven ? 1.0 : -1.0);
      rig.wheels[w].visible = multi || atHead;
      rig.wheels[w].localTransform =
          vm.Matrix4.translation(
              p + sd * (_width / 2 + 0.005) - up + vm.Vector3(0, 0.15, 0),
            )
            ..rotateY(math.atan2(-sd.z, sd.x))
            ..rotateZ(math.pi / 2)
            ..scaleByVector3(vm.Vector3(0.3, 0.08, 0.3));
    }
  }

  /// Açılış: o an tahtadaki her otobüs için Rapier'de düşen bir vekil kutu.
  void _dropIn() {
    var i = 0;
    for (final entry in _Bus3D.frames.entries) {
      final rig = _rig(entry.key, entry.value);
      final h = 2.5 + i * 0.7;
      rig.proxyRest = 0;
      final proxy =
          fs.Node(
              localTransform: vm.Matrix4.translation(vm.Vector3(i * 3.0, h, 0)),
            )
            ..addComponent(fsp.RigidBody(type: fsp.BodyType.dynamic_, mass: 1))
            ..addComponent(
              fsp.Collider(
                shape: fsp.BoxShape(halfExtents: vm.Vector3(0.4, 0.001, 0.4)),
                material: const fsp.PhysicsMaterial(restitution: 0.35),
              ),
            );
      _scene.add(proxy);
      rig.proxy = proxy;
      i++;
    }
  }

  bool _dropped = false;

  /// Saniye cinsinden geçen süre (göz animasyonu için).
  double _t = 0;

  void _tick(Duration elapsed) {
    _t = elapsed.inMicroseconds / 1e6;
    if (!_dropped && _Bus3D.frames.isNotEmpty) {
      _dropped = true;
      _dropIn();
    }
    for (final key in _rigs.keys.toList()) {
      if (!_Bus3D.frames.containsKey(key)) {
        final rig = _rigs.remove(key)!;
        _scene.remove(rig.root);
        if (rig.proxy != null) _scene.remove(rig.proxy!);
      }
    }
    for (final MapEntry(:key, value: f) in _Bus3D.frames.entries) {
      final rig = _rig(key, f);
      var lift = 0.0;
      final proxy = rig.proxy;
      if (proxy != null) {
        lift = math.max(0, proxy.globalTransform.getTranslation().y);
      }
      _pose(rig, f, lift, key.hashCode);
      _vanish(rig, f);
    }
  }

  /// Kaybolan otobüs: kökü kendi merkezi etrafında ölçekler ve yükseltir.
  void _vanish(_BusRig rig, _Bus3DFrame f) {
    final v = f.vanish;
    if (v <= 0) {
      rig.root.localTransform = vm.Matrix4.identity();
      return;
    }
    var sum = Offset.zero;
    for (final p in f.points) {
      sum += p;
    }
    final c = _world(sum / f.points.length.toDouble());
    final s = v < 0.2
        ? 1 + 0.75 * v
        : 1.15 * math.pow(1 - (v - 0.2) / 0.8, 1.5).toDouble();
    rig.root.localTransform =
        vm.Matrix4.translation(
            vm.Vector3(c.x, 0.9 * v, c.z),
          )
          ..scaleByVector3(vm.Vector3.all(math.max(s, 0.001)))
          ..translateByVector3(vm.Vector3(-c.x, 0, -c.z));
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const SizedBox.shrink();
    final dist = BoardCamera.distance(widget.height) / widget.cell;
    return IgnorePointer(
      child: fs.SceneView(
        _scene,
        onTick: (elapsed, _) => _tick(elapsed),
        camera: fs.PerspectiveCamera(
          fovRadiansY: BoardCamera.fov,
          position: vm.Vector3(
            0,
            dist * math.cos(BoardCamera.tilt),
            dist * math.sin(BoardCamera.tilt),
          ),
          target: vm.Vector3.zero(),
          up: vm.Vector3(0, 0, -1),
        ),
      ),
    );
  }
}
