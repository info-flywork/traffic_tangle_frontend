part of '../settings_view.dart';

/// AR-30: yüklü düzenin iskeleti — aynı boşluklar ve ölçüler.
class SettingsSkeletonBody extends StatelessWidget {
  const SettingsSkeletonBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF3A3FD8),
      child: AppSkeleton(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 54, 16, 34),
          child: Column(
            spacing: 16,
            children: [
              AppSkeletonBox(width: 150, height: 44, radius: 22),
              Spacer(),
              AppSkeletonBox(width: double.infinity, height: 224, radius: 24),
              Spacer(),
              AppSkeletonBox(width: double.infinity, height: 56, radius: 18),
              AppSkeletonBox(width: double.infinity, height: 56, radius: 18),
            ],
          ),
        ),
      ),
    );
  }
}
