part of '../splash_view.dart';

/// 'flywork' zıplama animasyonu (Figma `01-01-splash (bounce)`): harfler
/// soldan sağa sırayla alttan zıplayarak gelir (1,1 sn), kalan sürede yazı
/// durur. Dokunarak geçilmez.
class SplashAnimatingBody extends StatefulWidget {
  const SplashAnimatingBody({super.key}) : animate = true;

  /// Yazı tam görünür (Ready durumu / durağan kare).
  const SplashAnimatingBody.ready({super.key}) : animate = false;

  final bool animate;

  @override
  State<SplashAnimatingBody> createState() => _SplashAnimatingBodyState();
}

class _SplashAnimatingBodyState extends State<SplashAnimatingBody>
    with SingleTickerProviderStateMixin {
  /// Figma zaman çizelgesi: 2 sn.
  static const Duration _duration = Duration(milliseconds: 2000);

  /// Figma'daki yazı yerine oturtur: çerçeve ortanın 9 px altında, 8 px satır
  /// boşluğu farkı; yatayda son harfin eksi harf aralığının yarısı.
  static const Offset _textOffset = Offset(1.6, 17);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
  );
  _SplashLogo? _logo;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      (_controller..addStatusListener((status) {
            if (status == AnimationStatus.completed && mounted) {
              context.read<SplashBloc>().add(const SplashAnimationFinished());
            }
          }))
          .forward();
    } else {
      _controller.value = 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final text = LocaleKeys.splash_brand_name.tr();
    if (_logo?.text == text) return;
    _logo?.dispose();
    _logo = _SplashLogo(text);
  }

  @override
  void dispose() {
    _controller.dispose();
    _logo?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logo = _logo!;
    return Center(
      child: Transform.translate(
        offset: _textOffset,
        child: Semantics(
          label: logo.text,
          child: CustomPaint(
            size: logo.size,
            painter: _SplashLogoPainter(logo, _controller, _duration),
          ),
        ),
      ),
    );
  }
}
