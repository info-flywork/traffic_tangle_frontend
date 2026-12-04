import 'dart:math' as math;

import 'package:flutter/material.dart' hide BoxShape, Material;
import 'package:flutter_scene/physics.dart';
import 'package:flutter_scene/scene.dart';
import 'package:flutter_scene_rapier/flutter_scene_rapier.dart';
import 'package:traffic_tangle/domain/game/level.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// 3D önizleme (flutter_scene + Rapier): bölümün tahtası, kapıları ve
/// otobüsleri 3D sahnede. Açılışta otobüs parçaları Rapier ile tahtaya
/// düşüp yerine oturur. Oyun mantığı henüz bağlı değil.
class BoardSceneView extends StatefulWidget {
  const BoardSceneView({required this.level, super.key});

  final LevelDefinition level;

  @override
  State<BoardSceneView> createState() => _BoardSceneViewState();
}

class _BoardSceneViewState extends State<BoardSceneView> {
  final Scene _scene = Scene();
  Object? _error;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _build();
  }

  Future<void> _build() async {
    try {
      await Scene.initializeStaticResources();
      await RapierWorld.ensureInitialized();
      final world = PhysicsWorld(RapierWorld(gravity: vm.Vector3(0, -9.81, 0)));
      _scene.root.addComponent(world);
      _scene.directionalLight = DirectionalLight(
        direction: vm.Vector3(-0.35, -1, -0.55),
        intensity: 3.2,
        castsShadow: true,
      );
      _scene.exposure = 0.9;
      _addBoard();
      _addGates();
      _addBuses();
      if (mounted) setState(() => _ready = true);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  LevelDefinition get _level => widget.level;

  /// Hücre merkezi (tahta ortası orijinde, z ekrana doğru). Sahnenin x ekseni
  /// bu kamerada ekranın soluna baktığı için sütun eksiyle çevrilir.
  vm.Vector3 _cell(num r, num c, double y) => vm.Vector3(
    (_level.cols - 1) / 2 - c,
    y,
    r - (_level.rows - 1) / 2,
  );

  /// Renkler sRGB verilir; malzeme doğrusal (linear) renk bekler, yoksa
  /// sahne soluk görünür.
  static double _lin(double c) => math.pow(c, 2.2).toDouble();

  static PhysicallyBasedMaterial _mat(
    double r,
    double g,
    double b, {
    double roughness = 0.45,
  }) => PhysicallyBasedMaterial()
    ..baseColorFactor = vm.Vector4(_lin(r), _lin(g), _lin(b), 1)
    ..roughnessFactor = roughness
    ..metallicFactor = 0;

  static PhysicallyBasedMaterial _carMat(CarColor c) => switch (c) {
    CarColor.red => _mat(0.98, 0.27, 0.22, roughness: 0.3),
    CarColor.blue => _mat(0.18, 0.76, 0.99, roughness: 0.3),
    CarColor.yellow => _mat(1, 0.78, 0.03, roughness: 0.3),
    CarColor.green => _mat(0.30, 0.75, 0.25, roughness: 0.3),
  };

  Node _box(
    vm.Vector3 at,
    vm.Vector3 size,
    Material m, {
    bool dynamic = false,
  }) {
    final node = Node(
      localTransform: vm.Matrix4.translation(at),
      mesh: Mesh(CuboidGeometry(size), m),
    );
    if (dynamic) {
      node
        ..addComponent(RigidBody(type: BodyType.dynamic_, mass: 1))
        ..addComponent(Collider(shape: BoxShape(halfExtents: size / 2)));
    }
    _scene.add(node);
    return node;
  }

  void _addBoard() {
    final w = _level.cols.toDouble();
    final h = _level.rows.toDouble();
    // Tepsi (beyaz kenar) ve lacivert kuyu; fiziksel zemin.
    final tray =
        Node(
            localTransform: vm.Matrix4.translation(vm.Vector3(0, -0.35, 0)),
            mesh: Mesh(
              CuboidGeometry(vm.Vector3(w + 1.2, 0.5, h + 1.2)),
              _mat(0.96, 0.95, 0.92),
            ),
          )
          ..addComponent(RigidBody(type: BodyType.fixed))
          ..addComponent(
            Collider(
              shape: BoxShape(
                halfExtents: vm.Vector3((w + 1.2) / 2, 0.25, (h + 1.2) / 2),
              ),
            ),
          );
    _scene.add(tray);
    _box(
      vm.Vector3(0, -0.08, 0),
      vm.Vector3(w + 0.2, 0.06, h + 0.2),
      _mat(0.17, 0.18, 0.39),
    );
    final cellMat = _mat(0.27, 0.29, 0.6, roughness: 0.7);
    for (var r = 0; r < _level.rows; r++) {
      for (var c = 0; c < _level.cols; c++) {
        _box(_cell(r, c, -0.04), vm.Vector3(0.9, 0.04, 0.9), cellMat);
      }
    }
  }

  void _addGates() {
    for (final g in _level.gates) {
      final (r, c) = switch (g.side) {
        GateSide.top => (-0.85, g.index.toDouble()),
        GateSide.bottom => (_level.rows - 0.15, g.index.toDouble()),
        GateSide.left => (g.index.toDouble(), -0.85),
        GateSide.right => (g.index.toDouble(), _level.cols - 0.15),
      };
      final horizontal = g.side == GateSide.top || g.side == GateSide.bottom;
      _box(
        _cell(r, c, 0.05),
        horizontal ? vm.Vector3(1, 0.3, 0.55) : vm.Vector3(0.55, 0.3, 1),
        _carMat(g.color),
      );
    }
  }

  static vm.Matrix4 _at(vm.Vector3 p) => vm.Matrix4.translation(p);

  /// Silindiri (yerel Y ekseni) [axis] yönüne yatırır: tekerlek mili.
  static vm.Matrix4 _cylinderAlong(vm.Vector3 p, vm.Vector3 axis) {
    final m = _at(p);
    if (axis.x.abs() > 0.5) {
      m.rotateZ(math.pi / 2);
    } else {
      m.rotateX(math.pi / 2);
    }
    return m;
  }

  /// Her otobüs tek gövde: hücre kutuları + aradaki bağlantılar + yuvarlak
  /// uçlar; Rapier'de tek dinamik cisim (birleşik çarpışma şekli).
  void _addBuses() {
    final glass = _mat(0.10, 0.13, 0.22, roughness: 0.1);
    final white = _mat(1, 1, 1, roughness: 0.3);
    final black = _mat(0.04, 0.04, 0.06, roughness: 0.2);
    final tire = _mat(0.10, 0.10, 0.13, roughness: 0.8);
    const hh = 0.25; // gövde yarı yüksekliği
    var drop = 0;
    for (final car in _level.cars) {
      final cells = car.body;
      if (cells == null || cells.isEmpty) continue;
      final m = _carMat(car.color);
      final pts = [for (final (r, c) in cells) _cell(r, c, 0)];
      final center =
          pts.fold(vm.Vector3.zero(), (a, b) => a + b) / pts.length.toDouble();
      final y = 2.2 + drop * 0.8;
      final bus = Node(localTransform: _at(center + vm.Vector3(0, y, 0)));
      final colliders = <CompoundChild>[];
      vm.Vector3 local(vm.Vector3 p) => p - center;

      void part(vm.Vector3 at, vm.Vector3 size, {bool collide = true}) {
        bus.add(
          Node(localTransform: _at(at), mesh: Mesh(CuboidGeometry(size), m)),
        );
        if (collide) {
          colliders.add(
            CompoundChild(
              shape: BoxShape(halfExtents: size / 2),
              localPose: _at(at),
            ),
          );
        }
      }

      final n = pts.length;
      for (var i = 0; i < n; i++) {
        final p = local(pts[i]);
        final isEnd = n > 1 && (i == 0 || i == n - 1);
        if (isEnd) {
          // Uç hücre: içe doğru yarım kutu + dışa yuvarlak burun (silindir).
          final inward = (pts[i == 0 ? 1 : n - 2] - pts[i]).normalized();
          final half = inward * 0.2;
          part(
            p + half,
            inward.x.abs() > 0.5
                ? vm.Vector3(0.4, 2 * hh, 0.8)
                : vm.Vector3(0.8, 2 * hh, 0.4),
            collide: false,
          );
          bus.add(
            Node(
              localTransform: _at(p),
              mesh: Mesh(
                CylinderGeometry(
                  topRadius: 0.4,
                  bottomRadius: 0.4,
                  height: 2 * hh,
                ),
                m,
              ),
            ),
          );
          colliders.add(
            CompoundChild(
              shape: BoxShape(halfExtents: vm.Vector3(0.4, hh, 0.4)),
              localPose: _at(p),
            ),
          );
        } else {
          part(p, vm.Vector3(0.8, 2 * hh, 0.8));
        }
        if (i + 1 < n) {
          final q = local(pts[i + 1]);
          final along = q - p;
          part(
            (p + q) / 2,
            along.x.abs() > 0.5
                ? vm.Vector3(0.22, 2 * hh - 0.02, 0.8)
                : vm.Vector3(0.8, 2 * hh - 0.02, 0.22),
          );
        }
      }

      // Tekerlekler: ön ve arka hücrede iki yanda.
      for (final i in {0, n - 1}) {
        final p = local(pts[i]);
        final dir = n > 1
            ? (pts[i] - pts[i == 0 ? 1 : n - 2]).normalized()
            : vm.Vector3(0, 0, -1);
        final side = vm.Vector3(-dir.z, 0, dir.x);
        for (final s in const [-1.0, 1.0]) {
          bus.add(
            Node(
              localTransform: _cylinderAlong(
                p - dir * 0.1 + side * (0.4 * s) + vm.Vector3(0, -0.1, 0),
                side,
              ),
              mesh: Mesh(
                CylinderGeometry(
                  topRadius: 0.16,
                  bottomRadius: 0.16,
                  height: 0.1,
                ),
                tire,
              ),
            ),
          );
        }
      }

      // Ön yüz: koyu ön cam ve üstünde iri gözler.
      final head = local(pts.first);
      final fwd = n > 1 ? (pts[0] - pts[1]).normalized() : vm.Vector3(0, 0, -1);
      final side = vm.Vector3(-fwd.z, 0, fwd.x);
      bus.add(
        Node(
          localTransform: _at(head + fwd * 0.12 + vm.Vector3(0, hh + 0.01, 0)),
          mesh: Mesh(
            CuboidGeometry(
              fwd.x.abs() > 0.5
                  ? vm.Vector3(0.26, 0.02, 0.62)
                  : vm.Vector3(0.62, 0.02, 0.26),
            ),
            glass,
          ),
        ),
      );
      for (final s in const [-1.0, 1.0]) {
        final eye =
            head + fwd * 0.12 + side * (0.15 * s) + vm.Vector3(0, hh + 0.06, 0);
        bus
          ..add(
            Node(
              localTransform: _at(eye),
              mesh: Mesh(SphereGeometry(radius: 0.1), white),
            ),
          )
          ..add(
            Node(
              localTransform: _at(eye + fwd * 0.05 + vm.Vector3(0, 0.05, 0)),
              mesh: Mesh(SphereGeometry(radius: 0.055), black),
            ),
          );
      }

      bus
        ..addComponent(RigidBody(type: BodyType.dynamic_, mass: n.toDouble()))
        ..addComponent(Collider(shape: CompoundShape(children: colliders)));
      _scene.add(bus);
      drop++;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(child: Text('3D başlatılamadı: $_error'));
    }
    if (!_ready) return const Center(child: CircularProgressIndicator());
    final d = (_level.rows > _level.cols ? _level.rows : _level.cols)
        .toDouble();
    return SceneView(
      _scene,
      camera: PerspectiveCamera(
        position: vm.Vector3(0, d * 2.9, d * 1.7),
        target: vm.Vector3(0, 0, 0.3),
      ),
    );
  }
}

/// `--dart-define=SCENE_PREVIEW=true` ile açılan tam ekran önizleme.
class BoardScenePreviewApp extends StatelessWidget {
  const BoardScenePreviewApp({required this.level, super.key});

  final LevelDefinition level;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF5B2BD9),
        body: SafeArea(child: BoardSceneView(level: level)),
      ),
    );
  }
}
