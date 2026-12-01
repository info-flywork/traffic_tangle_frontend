part of '../game_view.dart';

class GameErrorBody extends StatelessWidget {
  const GameErrorBody({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: AppErrorState(
        title: LocaleKeys.common_unexpected_error.tr(),
        retryLabel: LocaleKeys.common_retry.tr(),
        onRetry: onRetry,
      ),
    );
  }
}
