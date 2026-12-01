part of '../splash_view.dart';

/// AR-30: ilk kare — düz zemin (yazı daktilo ile gelir).
class SplashSkeletonBody extends StatelessWidget {
  const SplashSkeletonBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: ColorName.colorBgScreen,
      child: SizedBox.expand(),
    );
  }
}
