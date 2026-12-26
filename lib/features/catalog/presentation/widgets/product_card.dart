import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/core/widgets/app_network_image.dart';
import 'package:grocery_app/core/widgets/price_text.dart';
import 'package:grocery_app/core/widgets/state_views.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/category_widgets.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/product_actions.dart';

/// Picture of a product. A picture that cannot be loaded is replaced by the
/// drawing of its category, so the card still says what it is about.
class ProductImage extends StatelessWidget {
  const ProductImage({
    required this.url,
    required this.categoryId,
    this.semanticLabel,
    super.key,
  });

  ProductImage.of(Product product, {String? semanticLabel, Key? key})
    : this(
        url: product.imageUrl,
        categoryId: product.categoryId,
        semanticLabel: semanticLabel,
        key: key,
      );

  final String url;
  final String? categoryId;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final category = categoryId ?? '';
    return AppNetworkImage(
      url: url,
      semanticLabel: semanticLabel,
      fallback: ColoredBox(
        color: categoryTint(context, category),
        child: Center(
          child: FractionallySizedBox(
            widthFactor: 0.45,
            heightFactor: 0.45,
            child: SvgPicture.asset(categoryIcon(category)),
          ),
        ),
      ),
    );
  }
}

/// Grid card: picture (+ discount, rating, favorite), name, price and the
/// quantity in the cart. Tapping the card opens the product details.
class ProductCard extends StatelessWidget {
  const ProductCard({required this.product, super.key});

  final Product product;

  static String heroTag(Product product) => 'product-image-${product.id}';

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final name = product.localizedName(context.languageCode);

    return Card(
      child: InkWell(
        onTap: () =>
            context.push(AppRoutes.product(product.id), extra: product),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) => SizedBox(
                // The same share of the card that the grid counts on.
                height: constraints.maxWidth > 250
                    ? constraints.maxWidth * 0.5
                    : constraints.maxWidth * 0.8,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: heroTag(product),
                      child: ProductImage.of(product),
                    ),
                    if (product.hasDiscount)
                      PositionedDirectional(
                        top: spacing.sm,
                        start: spacing.sm,
                        child: DiscountBadge(percent: product.discountPercent),
                      ),
                    if (product.rating case final rating?)
                      PositionedDirectional(
                        bottom: spacing.sm,
                        start: spacing.sm,
                        child: RatingLabel(rating: rating, onPicture: true),
                      ),
                    PositionedDirectional(
                      top: spacing.xxs,
                      end: spacing.xxs,
                      child: FavoriteButton(product: product),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  spacing.sm,
                  spacing.sm,
                  spacing.sm,
                  spacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: spacing.xs),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                          PriceText(
                            price: product.price,
                            oldPrice: product.oldPrice,
                            style: context.textTheme.titleSmall,
                            axis: Axis.horizontal,
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    CartQuantityControl(product: product),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DiscountBadge extends StatelessWidget {
  const DiscountBadge({required this.percent, super.key});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.discountContainer,
        borderRadius: BorderRadius.circular(spacing.radiusSm),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.sm,
          vertical: spacing.xxs,
        ),
        child: Text(
          context.l10n.discountBadge(percent),
          style: context.textTheme.labelSmall?.copyWith(
            color: colors.onDiscountContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class RatingLabel extends StatelessWidget {
  const RatingLabel({required this.rating, this.onPicture = false, super.key});

  final double rating;

  /// Adds a background, for use over a picture.
  final bool onPicture;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final value = rating.toStringAsFixed(1);
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, size: 16, color: context.colors.rating),
        SizedBox(width: spacing.xxs),
        Text(value, style: context.textTheme.labelMedium),
      ],
    );
    return Semantics(
      label: context.l10n.ratingLabel(value),
      excludeSemantics: true,
      child: onPicture
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: context.colorScheme.surface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(spacing.radiusSm),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: spacing.xs),
                child: label,
              ),
            )
          : label,
    );
  }
}

/// Sliver grid of [ProductCard]s with responsive columns.
class SliverProductGrid extends StatelessWidget {
  const SliverProductGrid({required this.products, super.key})
    : _isPreview = false;

  /// The first products only: two rows without a gap at the end, whatever the
  /// width of the screen. Four products where one fits in a row.
  const SliverProductGrid.preview({required this.products, super.key})
    : _isPreview = true;

  final List<Product> products;
  final bool _isPreview;

  static int _previewCount(int columns, int available) {
    final count = min(columns == 1 ? 4 : columns * 2, available);
    return count < columns ? count : count - count % columns;
  }

  @override
  Widget build(BuildContext context) {
    final delegate = productGridDelegate(context);
    return SliverPadding(
      padding: EdgeInsets.all(context.spacing.lg),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) => SliverGrid.builder(
          gridDelegate: delegate,
          itemCount: _isPreview
              ? _previewCount(
                  delegate.columnsFor(constraints.crossAxisExtent),
                  products.length,
                )
              : products.length,
          itemBuilder: (context, index) => ProductCard(
            key: ValueKey(products[index].id),
            product: products[index],
          ),
        ),
      ),
    );
  }
}
