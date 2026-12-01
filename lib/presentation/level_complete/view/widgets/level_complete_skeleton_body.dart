part of '../level_complete_view.dart';

/// İlk kare: sonuç oyundan extra ile hazır geldiği için iskelet kartı
/// gösterilmez (kart iki kez yükleniyormuş gibi görünüyordu); yalnız zemin.
class LevelCompleteSkeletonBody extends StatelessWidget {
  const LevelCompleteSkeletonBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: ColorName.colorBlue200,
      child: SizedBox.expand(),
    );
  }
}
