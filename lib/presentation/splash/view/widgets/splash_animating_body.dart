part of '../splash_view.dart';

/// 'flywork' daktilo animasyonu (~2 sn, harf harf). Dokunarak geçilmez.
class SplashAnimatingBody extends StatefulWidget {
  const SplashAnimatingBody({super.key, this.animate = true});

  /// false ise yazı tam görünür (Ready durumu / durağan kare).
  final bool animate;

  @override
  State<SplashAnimatingBody> createState() => _SplashAnimatingBodyState();
}

class _SplashAnimatingBodyState extends State<SplashAnimatingBody>
    with SingleTickerProviderStateMixin {
  static const Duration _typingDuration = Duration(milliseconds: 2000);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _typingDuration,
  );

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
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = LocaleKeys.splash_brand_name.tr();
    final style = AppTextStyles.display64Regular.copyWith(
      color: ColorName.colorTextPrimary,
      letterSpacing: -3.2,
    );
    return ColoredBox(
      color: ColorName.colorBgScreen,
      child: SafeArea(
        bottom: false,
        child: AppFitBody(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 34),
            child: Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final shown = (_controller.value * text.length).ceil().clamp(
                    0,
                    text.length,
                  );
                  // Tam metin yer ayırır; yazılmamış harfler saydam
                  // (kayma yok).
                  return Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: text.substring(0, shown)),
                        TextSpan(
                          text: text.substring(shown),
                          style: TextStyle(
                            color: ColorName.colorWhite.withValues(alpha: 0),
                          ),
                        ),
                      ],
                    ),
                    style: style,
                    maxLines: 1,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
