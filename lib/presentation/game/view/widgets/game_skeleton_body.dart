part of '../game_view.dart';

/// AR-30: yüklü düzenin iskeleti — aynı boşluklar ve ölçüler.
class GameSkeletonBody extends StatelessWidget {
  const GameSkeletonBody({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: ColorName.colorBlue200,
      child: SafeArea(
        bottom: false,
        child: AppSkeleton(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 34),
            child: Column(
              spacing: 12,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AppSkeletonBox(width: 48, height: 48, circle: true),
                    AppSkeletonBox(width: 130, height: 44, radius: 22),
                  ],
                ),
                const AppSkeletonBox(height: 108, radius: 24),
                const AppSkeletonBox(height: 102, radius: 18),
                const AppSkeletonBox(width: 230, height: 56, radius: 28),
                // Tahta kutusu kalan alana sığar (küçük ekranda taşmasın).
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, c) {
                      final side = c.biggest.shortestSide.clamp(0.0, 356.0);
                      return Align(
                        alignment: Alignment.topCenter,
                        child: AppSkeletonBox(
                          width: side,
                          height: side,
                          radius: 24,
                        ),
                      );
                    },
                  ),
                ),
                Row(
                  spacing: 8,
                  children: List.generate(
                    4,
                    (_) => const Expanded(
                      child: AppSkeletonBox(height: 136, radius: 24),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
