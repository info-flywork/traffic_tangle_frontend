part of '../section_select_view.dart';

class SectionSelectErrorBody extends StatelessWidget {
  const SectionSelectErrorBody({required this.onRetry, super.key});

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
