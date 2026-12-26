import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:shimmer/shimmer.dart';

/// Centered icon + title + body + optional action. Base for empty/error.
class MessageView extends StatelessWidget {
  const MessageView({
    required this.icon,
    required this.title,
    this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(spacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Icon(icon, size: 64, color: context.colorScheme.primary),
              ),
              SizedBox(height: spacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: context.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (message != null) ...[
                SizedBox(height: spacing.sm),
                Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (action != null) ...[SizedBox(height: spacing.xl), action!],
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    required this.icon,
    required this.title,
    this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return MessageView(
      icon: icon,
      title: title,
      message: message,
      action: action,
    );
  }
}

/// Localized error state with a retry button. Offline failures get an
/// offline icon so the cause is clear without relying on color.
class ErrorView extends StatelessWidget {
  const ErrorView({required this.failure, this.onRetry, super.key});

  final Failure failure;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isOffline = failure is NetworkFailure;
    return MessageView(
      icon: isOffline ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
      title: failure.message(l10n),
      action: onRetry == null
          ? null
          : FilledButton.tonalIcon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l10n.retry),
            ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

/// Shimmering placeholder block used to build skeleton layouts.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({this.width, this.height, this.radius, super.key});

  final double? width;
  final double? height;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Shimmer.fromColors(
      baseColor: colors.shimmerBase,
      highlightColor: colors.shimmerHighlight,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: colors.shimmerBase,
          borderRadius: BorderRadius.circular(
            radius ?? context.spacing.radiusMd,
          ),
        ),
      ),
    );
  }
}

/// Grid of card-shaped skeletons matching the product grid layout.
class ProductGridSkeleton extends StatelessWidget {
  const ProductGridSkeleton({this.itemCount = 6, super.key});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return Semantics(
      label: context.l10n.loading,
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.all(spacing.lg),
        gridDelegate: productGridDelegate(context),
        itemCount: itemCount,
        itemBuilder: (_, _) => SkeletonBox(radius: spacing.radiusLg),
      ),
    );
  }
}

/// Responsive product grid: the column count follows the available width, and
/// both follow the text size, so that large fonts never overflow.
ProductGridDelegate productGridDelegate(BuildContext context) {
  return ProductGridDelegate(
    spacing: context.spacing.md,
    textScale: MediaQuery.textScalerOf(context).scale(14) / 14,
  );
}

class ProductGridDelegate extends SliverGridDelegate {
  const ProductGridDelegate({required this.spacing, required this.textScale});

  final double spacing;
  final double textScale;

  /// Narrower than this, a card has no room for a price and its buttons.
  static const _minTileWidth = 132;

  double _tileWidth(double width, int columns) =>
      (width - spacing * (columns - 1)) / columns;

  /// How many cards fit next to each other in [width].
  int columnsFor(double width) {
    // Material window size classes: compact < 600 <= medium < 840 <= expanded.
    var columns = width < 600
        ? 2
        : width < 840
        ? 3
        : width < 1200
        ? 4
        : 5;
    while (columns > 1 &&
        _tileWidth(width, columns) < _minTileWidth * textScale) {
      columns--;
    }
    return columns;
  }

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    final columns = columnsFor(constraints.crossAxisExtent);
    final tileWidth = _tileWidth(constraints.crossAxisExtent, columns);
    // The picture, then two lines of name, the price (which wraps with large
    // text) and the row of buttons.
    final picture = tileWidth * (columns == 1 ? 0.5 : 0.8);
    final text = (textScale <= 1.2 ? 64 : 86) * textScale + 76;
    final tileHeight = picture + text;
    return SliverGridRegularTileLayout(
      crossAxisCount: columns,
      mainAxisStride: tileHeight + spacing,
      crossAxisStride: tileWidth + spacing,
      childMainAxisExtent: tileHeight,
      childCrossAxisExtent: tileWidth,
      reverseCrossAxis: axisDirectionIsReversed(constraints.crossAxisDirection),
    );
  }

  @override
  bool shouldRelayout(ProductGridDelegate oldDelegate) =>
      spacing != oldDelegate.spacing || textScale != oldDelegate.textScale;
}

/// A message in the flow of a page, for a part that did not work while the
/// rest did.
class RetryCard extends StatelessWidget {
  const RetryCard({required this.message, required this.onRetry, super.key});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.lg,
        vertical: spacing.sm,
      ),
      child: Card(
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            spacing.lg,
            spacing.sm,
            spacing.sm,
            spacing.sm,
          ),
          child: Row(
            children: [
              Expanded(child: Text(message)),
              TextButton(onPressed: onRetry, child: Text(context.l10n.retry)),
            ],
          ),
        ),
      ),
    );
  }
}
