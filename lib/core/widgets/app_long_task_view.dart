import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/theme/app_spacing.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';
import 'package:traffic_tangle/core/widgets/app_loading.dart';

/// Uzun iş (> 10 sn: yapay zekâ analizi, rapor, PDF) — skill:
/// long-running-jobs.
/// Kullanıcı hiçbir an "donmuş mu?" diye düşünmez: aşamalar (biten ✓, süren
/// gösterge, bekleyen soluk), yumuşak ilerleyen çubuk, tahmini kalan süre ve
/// isteğe bağlı "arka planda devam et" (bitince bildirim / ekran güncellenir).
///
/// ```dart
/// AppLongTaskView(
///   stages: [
///     ('reading', LocaleKeys.analyze_stage_reading.tr()),
///     ('analyzing', LocaleKeys.analyze_stage_analyzing.tr()),
///     ('saving', LocaleKeys.analyze_stage_saving.tr()),
///   ],
///   current: task.stage,            // TaskStatus.stage
///   progress: task.progress / 100,
///   etaText: task.etaS == null ? null : LocaleKeys.common_eta.tr(args: […]),
///   onContinueInBackground: () => context.pop(),
///   continueLabel: LocaleKeys.common_continue_in_background.tr(),
/// )
/// ```
class AppLongTaskView extends StatelessWidget {
  const AppLongTaskView({
    required this.stages,
    required this.current,
    required this.progress,
    this.title,
    this.etaText,
    this.onContinueInBackground,
    this.continueLabel,
    super.key,
  });

  /// (anahtar, gösterilecek metin) — anahtar backend'in `stage` değeri.
  final List<(String, String)> stages;
  final String? current;

  /// 0..1
  final double progress;
  final String? title;
  final String? etaText;
  final VoidCallback? onContinueInBackground;
  final String? continueLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final at = stages.indexWhere((s) => s.$1 == current);
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title!, style: AppTextStyles.titleMedium),
            const SizedBox(height: AppSpacing.m),
          ],
          for (var i = 0; i < stages.length; i++)
            _StageRow(label: stages[i].$2, state: _stateOf(i, at)),
          const SizedBox(height: AppSpacing.m),
          TweenAnimationBuilder<double>(
            tween: Tween(end: progress.clamp(0, 1)),
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.s),
              child: LinearProgressIndicator(
                value: v,
                minHeight: 6,
                backgroundColor: colors.onSurface.withValues(alpha: 0.08),
                color: colors.primary,
              ),
            ),
          ),
          if (etaText != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              etaText!,
              style: AppTextStyles.bodyMedium.copyWith(
                color: colors.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
          if (onContinueInBackground != null && continueLabel != null) ...[
            const SizedBox(height: AppSpacing.m),
            TextButton(
              onPressed: onContinueInBackground,
              child: Text(continueLabel!),
            ),
          ],
        ],
      ),
    );
  }

  _StageState _stateOf(int i, int at) {
    if (at < 0) return i == 0 ? _StageState.active : _StageState.pending;
    if (i < at) return _StageState.done;
    return i == at ? _StageState.active : _StageState.pending;
  }
}

enum _StageState { done, active, pending }

class _StageRow extends StatelessWidget {
  const _StageRow({required this.label, required this.state});

  final String label;
  final _StageState state;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final icon = switch (state) {
      _StageState.done => Icon(
        Icons.check_circle,
        key: const ValueKey('done'),
        size: 20,
        color: colors.primary,
      ),
      _StageState.active => const SizedBox.square(
        key: ValueKey('active'),
        dimension: 20,
        child: AppLoading(size: 16),
      ),
      _StageState.pending => Icon(
        Icons.circle_outlined,
        key: const ValueKey('pending'),
        size: 20,
        color: colors.onSurface.withValues(alpha: 0.3),
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: icon,
          ),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: AppTextStyles.bodyMedium.copyWith(
                color: state == _StageState.pending
                    ? colors.onSurface.withValues(alpha: 0.45)
                    : colors.onSurface,
                fontWeight: state == _StageState.active
                    ? FontWeight.w600
                    : FontWeight.w400,
              ),
              child: Text(label),
            ),
          ),
        ],
      ),
    );
  }
}
