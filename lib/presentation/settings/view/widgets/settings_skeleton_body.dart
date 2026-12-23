part of '../settings_view.dart';

/// AR-30: yüklü düzenin iskeleti — aynı boşluklar ve ölçüler.
class SettingsSkeletonBody extends StatelessWidget {
  const SettingsSkeletonBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF3A3FD8),
      child: AppSkeleton(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14),
            child: AppSkeletonBox(width: 380, height: 540, radius: 32),
          ),
        ),
      ),
    );
  }
}
