part of '../splash_view.dart';

/// Yazının dizgisi: harfler tek tek hareket eder ama yerleri tam yazının
/// dizgisinden alınır, harf araları bozulmaz.
class _SplashLogo {
  _SplashLogo(this.text) {
    final whole = _layout(text, const Color(0xFFFFFFFF));
    size = whole.size;
    // Figma 'fl' ikilisini tek harf sayar (6 grup).
    final starts = [
      for (var i = 0; i < text.length; i++)
        if (!(i == 1 && text.startsWith('fl'))) i,
    ];
    for (var g = 0; g < starts.length; g++) {
      final start = starts[g];
      final end = g + 1 < starts.length ? starts[g + 1] : text.length;
      final box = whole.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: end),
      );
      lefts.add(box.first.left);
      widths.add(box.last.right - box.first.left);
      final part = text.substring(start, end);
      letters.add([
        for (final (_, color, shadows) in layers)
          _layout(part, color, shadows: shadows),
      ]);
    }
    whole.dispose();
  }

  /// Arkadan öne: (aşağı kayma, renk, gölge) — Figma `flywork 3D`.
  static const List<(double, Color, List<Shadow>)> layers = [
    (1, Color(0xFF8FE0BF), []),
    (2, Color(0xFF8FE0BF), []),
    (3, Color(0xFF8FE0BF), []),
    (
      4,
      Color(0xFF4DB88F),
      [Shadow(color: Color(0x5900261A), offset: Offset(0, 3), blurRadius: 6)],
    ),
    (0, Color(0xFFFFFFFF), []),
  ];

  final String text;
  late final Size size;
  final List<double> lefts = [];
  final List<double> widths = [];

  /// Harf → katman sırasıyla hazır dizgiler.
  final List<List<TextPainter>> letters = [];

  static TextPainter _layout(
    String text,
    Color color, {
    List<Shadow> shadows = const [],
  }) => TextPainter(
    text: TextSpan(
      text: text,
      style: AppTextStyles.display64Regular.copyWith(
        color: color,
        shadows: shadows,
      ),
    ),
    textDirection: ui.TextDirection.ltr,
    maxLines: 1,
  )..layout();

  void dispose() {
    for (final letter in letters) {
      for (final painter in letter) {
        painter.dispose();
      }
    }
  }
}

class _SplashLogoPainter extends CustomPainter {
  _SplashLogoPainter(this.logo, this.progress, this.duration)
    : super(repaint: progress);

  final _SplashLogo logo;
  final Animation<double> progress;
  final Duration duration;

  /// Figma `text_stagger`: her harf 293 ms sürer, 161 ms arayla başlar.
  static const double _letterMs = 293.333;
  static const double _staggerMs = 161.333;
  static const Curve _bounce = Cubic(0.45, 1.45, 0.8, 1);
  static const double _rise = 60;
  static const double _startScale = 0.4;

  @override
  void paint(Canvas canvas, Size size) {
    final ms = progress.value * duration.inMilliseconds;
    // Önce katman, sonra harf: hiçbir harfin yan yüzü komşusunun önüne geçmez.
    for (var l = 0; l < _SplashLogo.layers.length; l++) {
      final dy = _SplashLogo.layers[l].$1;
      for (var i = 0; i < logo.letters.length; i++) {
        final t = ((ms - i * _staggerMs) / _letterMs).clamp(0.0, 1.0);
        if (t == 0) continue;
        final v = _bounce.transform(t);
        final scale = _startScale + (1 - _startScale) * v;
        final center = Offset(
          logo.lefts[i] + logo.widths[i] / 2,
          dy + size.height / 2,
        );
        canvas
          ..save()
          ..translate(center.dx, center.dy + _rise * (1 - v))
          ..scale(scale)
          ..translate(-center.dx, -center.dy);
        final fading = v < 1 && t < 1;
        if (fading) {
          canvas.saveLayer(
            null,
            Paint()..color = Color.fromRGBO(0, 0, 0, v.clamp(0.0, 1.0)),
          );
        }
        logo.letters[i][l].paint(canvas, Offset(logo.lefts[i], dy));
        if (fading) canvas.restore();
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_SplashLogoPainter old) => old.logo != logo;
}
