part of '../game_view.dart';

/// Bir otobüsün o anki şeridi (tahta çerçevesi koordinatlarında, baştan
/// kuyruğa) — 2D sürükleme / kayma animasyonu bunu yazar, 3D katman okur.
class _Bus3DFrame {
  _Bus3DFrame(this.points, this.color, {required this.frozen, this.shell});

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
  late final fs.Node windshield;
  late final fs.Node rear;
  late final List<fs.Node> eyes;
  late final List<fs.Node> pupils;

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
    super.key,
  });

  final double width;
  final double height;
  final double cell;
  final Object levelKey;

  /// Görünüm tahtadan her yönde bu kadar taşar: perspektifte yakın kenar
  /// kırpılmaz (ölçek ve hizalama aynı kalır).
  static const double pad = 64;
  /// Dış tepsinin kuyu kenarından taşma payı (px): 20 kenar + 9 dolgu + 2 çizgi.
  static const double tray = 31;

  /// Hücre dikdörtgenleri (çerçeve koordinatları): sahnede çukur karolar.
  final List<Rect> cells;

  /// Kapılar (çerçeve koordinatları): tepsi kenarında renkli bloklar.
  final List<_Gate3D> gates;

  @override
  State<_Bus3DLayer> createState() => _Bus3DLayerState();
}

class _Bus3DLayerState extends State<_Bus3DLayer> {
  static Future<void>? _init;

  late final fs.Scene _scene;
  final Map<Object, _BusRig> _rigs = {};
  bool _ready = false;

  static const double _hh = 0.28; // gövde yarı yüksekliği
  static const double _width = 0.8; // gövde genişliği (hücre)
  static const double _tilt = 20 * math.pi / 180;
  static const double _fov = 22 * math.pi / 180;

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
    try {
      _init ??= Future.wait([
        fs.Scene.initializeStaticResources(),
        rp.RapierWorld.ensureInitialized(),
      ]);
      await _init;
      _scene = fs.Scene();
      _scene
        ..directionalLight = fs.DirectionalLight(
          direction: vm.Vector3(-0.45, -1, -0.8),
          intensity: 4.2,
          castsShadow: true,
        )
        ..exposure = 0.95;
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
      _syncGates();
      if (!mounted) return;
      setState(() => _ready = true);
      _Bus3D.active.value = true;
    } on Object catch (e) {
      debugPrint('3D başlatılamadı: $e');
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
    final (_, base, light) = _SnakePainter._palette(c, frozen: frozen);
    return _mat(tone == 0 ? base : light, roughness: tone == 0 ? 0.28 : 0.2);
  });

  static final _glass = _mat(const Color(0xFF1A2236), roughness: 0.1);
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
  static final _sphere = fs.SphereGeometry(radius: 0.5);

  // --- koordinatlar ---------------------------------------------------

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
    final top = _mat(const Color(0xFF454B98), roughness: 0.75);
    final rim = _mat(const Color(0xFF2B2F68), roughness: 0.8);
    for (final r in widget.cells) {
      final c = _world(r.center);
      final w = r.width / widget.cell;
      final h = r.height / widget.cell;
      _scene
        ..add(
          fs.Node(
            localTransform: vm.Matrix4.translation(c + vm.Vector3(0, -0.06, 0))
              ..scaleByVector3(vm.Vector3(w, 0.1, h)),
            mesh: fs.Mesh(_cube, rim),
          ),
        )
        ..add(
          fs.Node(
            localTransform: vm.Matrix4.translation(c + vm.Vector3(0, -0.004, 0))
              ..scaleByVector3(vm.Vector3(w * 0.9, 0.006, h * 0.9)),
            mesh: fs.Mesh(_cube, top),
          ),
        );
    }
  }

  /// Lacivert kuyu tabanı + beyaz kabarık kenar (köşeleri yuvarlak).
  void _addWell() {
    final w = widget.width / widget.cell;
    final h = widget.height / widget.cell;
    final floor = _mat(const Color(0xFF2E3270), roughness: 0.85);
    final rim = _mat(Colors.white, roughness: 0.4);
    const t = 0.18; // kenar kalınlığı
    const top = 0.16; // kenarın üst yüzü
    const bottom = -0.12;
    const r = 0.22; // köşe yarıçapı
    void box(vm.Vector3 c, vm.Vector3 size, fs.Material m) => _scene.add(
      fs.Node(
        localTransform: vm.Matrix4.translation(c)..scaleByVector3(size),
        mesh: fs.Mesh(_cube, m),
      ),
    );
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

  /// Dış tepsi: yuvarlak köşeli beyaz levha + altında kahverengi kaide.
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

    slab(-0.75, -0.45, 0.12, _mat(const Color(0xFF8C7354), roughness: 0.8));
    slab(-0.45, -0.17, 0, _mat(const Color(0xFFF4F0E8), roughness: 0.5));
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
      final c = _world(g.rect.center - out * (GameBoardArea._gateOut - 4));
      final w = g.rect.width / widget.cell;
      final h = g.rect.height / widget.cell;
      final body = _carMat(g.color, frozen: false);
      add(
        fs.Node(
          localTransform: vm.Matrix4.translation(
            vm.Vector3(c.x, (top + bottom) / 2, c.z),
          )..scaleByVector3(vm.Vector3(w, top - bottom, h)),
          mesh: fs.Mesh(_cube, body),
        ),
      );
      final d = (_world(g.rect.center + out) - _world(g.rect.center))
        ..y = 0
        ..normalize();
      final sd = vm.Vector3(-d.z, 0, d.x);
      final y = top + 0.01;
      if (g.locked) {
        add(
          fs.Node(
            localTransform: vm.Matrix4.translation(vm.Vector3(c.x, y, c.z))
              ..scaleByVector3(vm.Vector3(0.3, 0.02, 0.3)),
            mesh: fs.Mesh(_cube, _black),
          ),
        );
        continue;
      }
      final tip = vm.Vector3(c.x, y, c.z) + d * 0.1;
      for (final k in const [-1.0, 1.0]) {
        final dir = (d + sd * k)..normalize();
        add(
          fs.Node(
            localTransform: _xf(
              tip - dir * 0.13,
              dir,
              vm.Vector3(0.3, 0.02, 0.08),
            ),
            mesh: fs.Mesh(_cube, _white),
          ),
        );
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
      ..windshield = part(_cube, _glass)
      ..rear = part(_cube, _glass)
      ..eyes = [part(_sphere, _white), part(_sphere, _white)]
      ..pupils = [part(_sphere, _black), part(_sphere, _black)]
      ..headlights = [part(_sphere, _lamp), part(_sphere, _lamp)]
      ..taillights = [part(_sphere, _brake), part(_sphere, _brake)]
      ..wheels = [for (var i = 0; i < 4; i++) part(_cyl, _tire)];
    rig.capBoxes.addAll([for (var i = 0; i < 4; i++) part(_cube, _black)]);
    rig.capCyls.addAll([for (var i = 0; i < 4; i++) part(_cyl, _black)]);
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
      return _carMat(rig.color!, frozen: rig.frozen, tone: tone);
    }
    return tone == 0
        ? _carMat(shell, frozen: rig.frozen)
        : _carMat(rig.color!, frozen: rig.frozen);
  }

  void _paint(_BusRig rig, _Bus3DFrame f) {
    rig
      ..color = f.color
      ..shell = f.shell
      ..frozen = f.frozen;
    final body = _toneMat(rig, 0);
    final top = _toneMat(rig, 1);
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

  void _ensure(
    _BusRig rig,
    List<fs.Node> list,
    int n,
    fs.Geometry g, {
    int tone = 0,
  }) {
    while (list.length < n) {
      final node = fs.Node(
        mesh: fs.Mesh(
          g,
          _toneMat(rig, tone),
        ),
      );
      rig.root.add(node);
      list.add(node);
    }
    for (var i = 0; i < list.length; i++) {
      list[i].visible = i < n;
    }
  }

  void _pose(_BusRig rig, _Bus3DFrame f, double lift) {
    final pts = [for (final p in f.points) _world(p, _hh + lift)];
    if (pts.isEmpty) {
      rig.root.visible = false;
      return;
    }
    rig.root.visible = true;
    final segs = pts.length - 1;
    _ensure(rig, rig.segments, segs, _cube);
    _ensure(rig, rig.tops, segs, _cube, tone: 1);
    _ensure(rig, rig.joints, pts.length, _cyl);
    _ensure(rig, rig.topJoints, pts.length, _cyl, tone: 1);
    for (var i = 0; i < segs; i++) {
      final a = pts[i];
      final b = pts[i + 1];
      final d = b - a;
      final len = d.length;
      final dir = len < 1e-4 ? vm.Vector3(1, 0, 0) : d / len;
      rig.segments[i].localTransform = _xf(
        (a + b) / 2,
        dir,
        vm.Vector3(len, 2 * _hh, _width),
      );
      rig.tops[i].localTransform = _xf(
        (a + b) / 2 + vm.Vector3(0, _hh + 0.005, 0),
        dir,
        vm.Vector3(len, 0.01, _width * 0.32),
      );
    }
    for (var i = 0; i < pts.length; i++) {
      final inner = i > 0 && i < pts.length - 1;
      rig.joints[i].visible = inner || pts.length == 1;
      rig.joints[i].localTransform = vm.Matrix4.translation(pts[i])
        ..scaleByVector3(vm.Vector3(_width, 2 * _hh - 0.006, _width));
      rig.topJoints[i].visible = inner;
      rig.topJoints[i].localTransform = vm.Matrix4.translation(
        pts[i] + vm.Vector3(0, _hh + 0.005, 0),
      )..scaleByVector3(vm.Vector3(_width * 0.32, 0.01, _width * 0.32));
    }
    // Uçlar: köşeleri yuvarlatılmış kare burun.
    final head = pts.first;
    final fwd = pts.length > 1
        ? (pts[0] - pts[1]).normalized()
        : vm.Vector3(0, 0, -1);
    final tail = pts.last;
    final back = pts.length > 1
        ? (pts.last - pts[pts.length - 2]).normalized()
        : -fwd;
    final multi = pts.length > 1;
    for (var e = 0; e < 2; e++) {
      final p = e == 0 ? head : tail;
      final d = e == 0 ? fwd : back;
      final sd = vm.Vector3(-d.z, 0, d.x);
      const reach = 0.4;
      const l = reach - _capR;
      for (final n in [
        rig.capBoxes[2 * e],
        rig.capBoxes[2 * e + 1],
        rig.capCyls[2 * e],
        rig.capCyls[2 * e + 1],
      ]) {
        n.visible = multi;
      }
      rig.capBoxes[2 * e].localTransform = _xf(
        p + d * (l / 2),
        d,
        vm.Vector3(l, 2 * _hh, _width),
      );
      rig.capBoxes[2 * e + 1].localTransform = _xf(
        p + d * (l + _capR / 2),
        d,
        vm.Vector3(_capR, 2 * _hh, _width - 2 * _capR),
      );
      for (var k = 0; k < 2; k++) {
        final c = p + d * l + sd * ((_width / 2 - _capR) * (k == 0 ? -1 : 1));
        rig.capCyls[2 * e + k].localTransform = vm.Matrix4.translation(c)
          ..scaleByVector3(vm.Vector3(2 * _capR, 2 * _hh, 2 * _capR));
      }
    }

    final side = vm.Vector3(-fwd.z, 0, fwd.x);
    final up = vm.Vector3(0, _hh, 0);
    // Ön cam: burnun üstünde geniş koyu şerit; gözler camın içinde.
    rig.windshield.localTransform = _xf(
      head + fwd * 0.2 + up + vm.Vector3(0, 0.006, 0),
      fwd,
      vm.Vector3(0.24, 0.012, 0.64),
    );
    for (var s = 0; s < 2; s++) {
      final k = s == 0 ? -1.0 : 1.0;
      final eye =
          head + fwd * 0.19 + side * (0.14 * k) + up + vm.Vector3(0, 0.03, 0);
      rig.eyes[s].localTransform = vm.Matrix4.translation(eye)
        ..scaleByVector3(vm.Vector3(0.21, 0.12, 0.21));
      rig.pupils[s].localTransform = vm.Matrix4.translation(
        eye + fwd * 0.035 + vm.Vector3(0, 0.035, 0),
      )..scaleByVector3(vm.Vector3(0.11, 0.07, 0.11));
      // Farlar: ön köşelerde sarı; arkada kırmızı stop lambaları.
      rig.headlights[s].localTransform = vm.Matrix4.translation(
        head + fwd * 0.38 + side * (0.24 * k) + up * 0.45,
      )..scaleByVector3(vm.Vector3.all(0.11));
      final bs = vm.Vector3(-back.z, 0, back.x);
      rig.taillights[s].visible = multi;
      rig.taillights[s].localTransform = vm.Matrix4.translation(
        tail + back * 0.38 + bs * (0.24 * k) + up * 0.45,
      )..scaleByVector3(vm.Vector3.all(0.1));
    }
    rig.rear.visible = multi;
    rig.rear.localTransform = _xf(
      tail + back * 0.24 + up + vm.Vector3(0, 0.006, 0),
      back,
      vm.Vector3(0.12, 0.012, 0.56),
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

  void _tick() {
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
      _pose(rig, f, lift);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const SizedBox.shrink();
    final viewH = (widget.height + 2 * _Bus3DLayer.pad) / widget.cell;
    final dist = viewH / 2 / math.tan(_fov / 2) * 1.0;
    return IgnorePointer(
      child: fs.SceneView(
        _scene,
        onTick: (_, _) => _tick(),
        camera: fs.PerspectiveCamera(
          fovRadiansY: _fov,
          position: vm.Vector3(
            0,
            dist * math.cos(_tilt),
            dist * math.sin(_tilt),
          ),
          target: vm.Vector3.zero(),
          up: vm.Vector3(0, 0, -1),
        ),
      ),
    );
  }
}
