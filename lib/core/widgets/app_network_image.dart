import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Ağ görseli (skill: flutter-data-layer, AR-30 / AR-32): disk önbelleği,
/// gösterildiği boyuta göre çözme (cihaz piksel oranıyla — 80 px avatar için
/// 4000 px fotoğraf çözülmez), yer kaplayan yer tutucu (ekran zıplamaz) ve kısa
/// belirme. Liste / avatarda küçük resmi (`thumbUrl`), detayda büyüğünü ver.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage(
    this.url, {
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = 0,
    this.placeholderColor,
    super.key,
  });

  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;
  final Color? placeholderColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final box = ColoredBox(
      color: placeholderColor ?? colors.onSurface.withValues(alpha: 0.06),
      child: SizedBox(width: width, height: height),
    );
    final u = url;
    Widget child;
    if (u == null || u.isEmpty) {
      child = box;
    } else {
      child = LayoutBuilder(
        builder: (context, c) {
          final dpr = MediaQuery.devicePixelRatioOf(context);
          final w = width ?? (c.hasBoundedWidth ? c.maxWidth : null);
          final h = height ?? (c.hasBoundedHeight ? c.maxHeight : null);
          return CachedNetworkImage(
            imageUrl: u,
            width: width,
            height: height,
            fit: fit,
            memCacheWidth: w == null ? null : (w * dpr).round(),
            memCacheHeight: w == null && h != null ? (h * dpr).round() : null,
            fadeInDuration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 200),
            // paket varsayılanı: yer tutucu 1 sn'de kaybolur — görsel geç
            // geliyor gibi görünür
            fadeOutDuration: Duration.zero,
            placeholder: (_, _) => box,
            errorWidget: (_, _, _) => box,
          );
        },
      );
    }
    return radius > 0
        ? ClipRRect(borderRadius: BorderRadius.circular(radius), child: child)
        : child;
  }
}
