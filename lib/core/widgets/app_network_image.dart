import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/core/widgets/state_views.dart';

/// Disk-cached network image decoded at display size.
///
/// `memCacheWidth` is derived from the laid-out width and the device pixel
/// ratio, so an 800px source shown in a 160dp tile is decoded at ~480px
/// instead of full size (audit P-01).
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    required this.url,
    this.fit = BoxFit.cover,
    this.semanticLabel,
    this.fallback,
    super.key,
  });

  final String url;
  final BoxFit fit;

  /// Null marks the image as decorative (excluded from semantics).
  final String? semanticLabel;

  /// Shown when the image cannot be loaded.
  final Widget? fallback;

  /// Replaces the network image in widget and golden tests, where the disk
  /// cache plugins are not available.
  @visibleForTesting
  static Widget Function(String url)? debugImageBuilder;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final logicalWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : 300.0;
        final cacheWidth = (logicalWidth * dpr).round().clamp(64, 1200);
        final image =
            debugImageBuilder?.call(url) ??
            CachedNetworkImage(
              imageUrl: url,
              fit: fit,
              width: constraints.hasBoundedWidth ? constraints.maxWidth : null,
              height: constraints.hasBoundedHeight
                  ? constraints.maxHeight
                  : null,
              memCacheWidth: cacheWidth,
              fadeInDuration: const Duration(milliseconds: 150),
              placeholder: (_, _) => const SkeletonBox(radius: 0),
              errorWidget: (context, _, _) =>
                  fallback ??
                  ColoredBox(
                    color: context.colorScheme.surfaceContainerHighest,
                    child: Center(
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
            );
        return semanticLabel == null
            ? ExcludeSemantics(child: image)
            : Semantics(image: true, label: semanticLabel, child: image);
      },
    );
  }
}
