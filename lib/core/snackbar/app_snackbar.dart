import 'dart:async';

import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/theme/app_motion.dart';
import 'package:traffic_tangle/core/theme/app_spacing.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';
import 'package:traffic_tangle/core/utils/enum/snackbar_type.dart';
import 'package:traffic_tangle/generated/colors.gen.dart';

/// Tüm snackbar'ların tek giriş noktası (overlay tabanlı).
/// `ScaffoldMessenger` kullanılmaz. Kayarak belirir / kaybolur (AppMotion).
///
/// Geri alınabilir işlerde onay diyaloğu yerine (skill:
/// flutter-waiting-and-guidance):
/// ```dart
/// AppSnackbar.show(context: context, text: LocaleKeys.post_deleted.tr(),
///   type: SnackBarType.info, actionLabel: LocaleKeys.common_undo.tr(),
///   onAction: () => _bloc.add(PostDeleteUndone(post)),
///   duration: const Duration(seconds: 5));
/// ```
final class AppSnackbar {
  AppSnackbar._();

  static OverlayEntry? _current;
  static Timer? _timer;
  static GlobalKey<_SnackContentState>? _key;

  static void show({
    required BuildContext context,
    required String text,
    required SnackBarType type,
    SnackBarPosition position = SnackBarPosition.top,
    Duration duration = const Duration(seconds: 2),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _remove();
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    final key = GlobalKey<_SnackContentState>();
    final entry = OverlayEntry(
      builder: (context) => _SnackContent(
        key: key,
        text: text,
        type: type,
        position: position,
        actionLabel: actionLabel,
        onAction: onAction == null
            ? null
            : () {
                onAction();
                _dismiss();
              },
      ),
    );
    _current = entry;
    _key = key;
    overlay.insert(entry);
    _timer = Timer(duration, _dismiss);
  }

  /// Ekran kapanırken açık bildirimi hemen kaldırır (süre sayacı kalmaz).
  static void clear() => _remove();

  /// Kayarak kaybolur, sonra kaldırılır.
  static void _dismiss() {
    _timer?.cancel();
    _timer = null;
    final state = _key?.currentState;
    final entry = _current;
    if (state == null || entry == null) return _remove();
    state.hide().then((_) {
      if (identical(_current, entry)) _remove();
    }).ignore();
  }

  static void _remove() {
    _timer?.cancel();
    _timer = null;
    _current?.remove();
    _current = null;
    _key = null;
  }
}

class _SnackContent extends StatefulWidget {
  const _SnackContent({
    required this.text,
    required this.type,
    required this.position,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String text;
  final SnackBarType type;
  final SnackBarPosition position;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  State<_SnackContent> createState() => _SnackContentState();
}

class _SnackContentState extends State<_SnackContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppMotion.medium,
    reverseDuration: AppMotion.fast,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: AppMotion.emphasized,
    reverseCurve: AppMotion.exit,
  );

  @override
  void initState() {
    super.initState();
    _c.forward().ignore();
  }

  Future<void> hide() => _c.reverse();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) _c.value = 1;
    final isTop = widget.position == SnackBarPosition.top;
    return Positioned(
      left: AppSpacing.m,
      right: AppSpacing.m,
      top: isTop ? MediaQuery.paddingOf(context).top + AppSpacing.xs : null,
      bottom: isTop
          ? null
          : MediaQuery.paddingOf(context).bottom + AppSpacing.m,
      child: FadeTransition(
        opacity: _t,
        child: SlideTransition(
          position: Tween(
            begin: Offset(0, isTop ? -0.4 : 0.4),
            end: Offset.zero,
          ).animate(_t),
          child: Material(
            color: widget.type.color,
            borderRadius: BorderRadius.circular(AppRadius.m),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.m),
              child: Row(
                children: [
                  Icon(widget.type.icon, color: ColorName.colorWhite),
                  const SizedBox(width: AppSpacing.s),
                  Expanded(
                    child: Text(
                      widget.text,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: ColorName.colorWhite,
                      ),
                    ),
                  ),
                  if (widget.actionLabel != null && widget.onAction != null)
                    TextButton(
                      onPressed: widget.onAction,
                      child: Text(
                        widget.actionLabel!,
                        style: AppTextStyles.labelLarge.copyWith(
                          color: ColorName.colorWhite,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
