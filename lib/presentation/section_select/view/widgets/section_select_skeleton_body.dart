part of '../section_select_view.dart';

/// AR-30: yüklü düzenin iskeleti — aynı boşluklar ve ölçüler.
class SectionSelectSkeletonBody extends StatelessWidget {
  const SectionSelectSkeletonBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: ColorName.colorBlue200,
      child: AppSkeleton(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 54, 16, 34),
          child: Column(
            spacing: 16,
            children: [
              AppSkeletonBox(width: 160, height: 44, radius: 22),
              Spacer(),
              AppSkeletonBox(height: 332, radius: 24),
              Spacer(),
              AppSkeletonBox(height: 56, radius: 18),
            ],
          ),
        ),
      ),
    );
  }
}
