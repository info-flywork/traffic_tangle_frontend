import 'dart:async';

import 'package:flutter/material.dart';
import 'package:traffic_tangle/core/network/network_status.dart';
import 'package:traffic_tangle/core/theme/app_spacing.dart';
import 'package:traffic_tangle/core/theme/app_text_styles.dart';
import 'package:traffic_tangle/core/widgets/app_button.dart';
import 'package:traffic_tangle/core/widgets/app_offline_view.dart';

/// Ekranın verisi hiç gelmediyse (depoda da yoksa) hata durumu — skill:
/// flutter-waiting-and-guidance: ne oldu + ne yapabilir + **Tekrar dene**.
/// Ekranda veri varken olan hata bunu GÖSTERMEZ: içerik kalır, snackbar çıkar
/// (AR-29).
///
/// **Çevrimdışı kendiliğinden:** internet gerçekten yoksa (`NetworkStatus`
/// kanıtladığında — 3 sn + yoklama; anlık sinyalle DEĞİL) projenin
/// `AppOfflineView`'ini gösterir ve internet dönünce [onRetry]'ı kendisi
/// çağırır: kullanıcı bir şeye basmadan ekran dolar. İnternet varken çevrimdışı
/// görünümü asla çizilmez.
class AppErrorState extends StatefulWidget {
  const AppErrorState({
    required this.title,
    required this.retryLabel,
    required this.onRetry,
    this.message,
    this.status,
    super.key,
  });

  final String title;
  final String? message;
  final String retryLabel;
  final VoidCallback onRetry;

  /// Test için; varsayılan `NetworkStatus.instance`.
  final NetworkStatus? status;

  @override
  State<AppErrorState> createState() => _AppErrorStateState();
}

class _AppErrorStateState extends State<AppErrorState> {
  late final NetworkStatus _status =
      widget.status ?? (NetworkStatus.instance..start());
  StreamSubscription<void>? _reconnected;

  @override
  void initState() {
    super.initState();
    _status.offline.addListener(_changed);
    // İnternet döndü → veri hiç yoktu: kendiliğinden yeniden yükle
    _reconnected = _status.reconnected.listen((_) => widget.onRetry());
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _status.offline.removeListener(_changed);
    unawaited(_reconnected?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_status.isOffline) return AppOfflineView(onRetry: widget.onRetry);
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: colors.onSurface.withValues(alpha: 0.4),
            ),
            const SizedBox(height: AppSpacing.m),
            Text(
              widget.title,
              style: AppTextStyles.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (widget.message case final message?) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                message,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: colors.onSurface.withValues(alpha: 0.6),
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: AppSpacing.l),
            AppButton(
              text: widget.retryLabel,
              onPressed: widget.onRetry,
              variant: AppButtonVariant.secondary,
            ),
          ],
        ),
      ),
    );
  }
}
