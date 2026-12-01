import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/network/network_status.dart';
import 'package:traffic_tangle/core/theme/app_motion.dart';
import 'package:traffic_tangle/core/theme/app_spacing.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';

/// Çevrimdışı şeridi (skill: flutter-waiting-and-guidance): internet gerçekten
/// yokken üstte ince şerit kayarak belirir, gelince kaybolur; ekranlar
/// önbellekteki veriyi göstermeye devam eder. `app.dart`'ta MaterialApp
/// `builder`'ında bir kez:
/// `builder: (context, child) => AppOfflineBanner(text: …, child: child!)`.
///
/// Durum [NetworkStatus]'tan gelir — telefonun anlık "bağlantı yok" sinyalinden
/// DEĞİL: o sinyal internet varken de bir an gelir ve şerit yanıp sönerdi.
class AppOfflineBanner extends StatefulWidget {
  const AppOfflineBanner({
    required this.text,
    required this.child,
    this.offline,
    super.key,
  });

  final String text;
  final Widget child;

  /// Test için; varsayılan `NetworkStatus.instance.offline`.
  final ValueListenable<bool>? offline;

  @override
  State<AppOfflineBanner> createState() => _AppOfflineBannerState();
}

class _AppOfflineBannerState extends State<AppOfflineBanner> {
  late final ValueListenable<bool> _status =
      widget.offline ?? (NetworkStatus.instance..start()).offline;

  bool get _offline => _status.value;

  @override
  void initState() {
    super.initState();
    _status.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _status.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        AnimatedSize(
          duration: AppMotion.of(context, AppMotion.medium),
          curve: AppMotion.standard,
          child: _offline
              ? Material(
                  color: colors.inverseSurface,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.m,
                        vertical: AppSpacing.xs,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.wifi_off_rounded,
                            size: 16,
                            color: colors.onInverseSurface,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              widget.text,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: colors.onInverseSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: _offline,
            child: widget.child,
          ),
        ),
      ],
    );
  }
}
