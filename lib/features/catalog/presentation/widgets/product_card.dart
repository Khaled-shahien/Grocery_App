import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/core/widgets/app_network_image.dart';
import 'package:grocery_app/core/widgets/price_text.dart';
import 'package:grocery_app/core/widgets/state_views.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/product_actions.dart';

/// Grid card: image (+ discount badge, favorite), name, rating, price and
/// add-to-cart. Tapping the card opens the product details.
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
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: heroTag(product),
                    child: AppNetworkImage(url: product.imageUrl),
                  ),
                  if (product.hasDiscount)
                    PositionedDirectional(
                      top: spacing.sm,
                      start: spacing.sm,
                      child: DiscountBadge(percent: product.discountPercent),
                    ),
                  PositionedDirectional(
                    top: spacing.xxs,
                    end: spacing.xxs,
                    child: FavoriteButton(product: product),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                spacing.md,
                spacing.sm,
                spacing.xs,
                spacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (product.rating != null) ...[
                    SizedBox(height: spacing.xxs),
                    RatingLabel(rating: product.rating!),
                  ],
                  SizedBox(height: spacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: PriceText(
                          price: product.price,
                          oldPrice: product.oldPrice,
                          style: context.textTheme.titleSmall,
                        ),
                      ),
                      AddToCartButton(product: product),
                    ],
                  ),
                ],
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
  const RatingLabel({required this.rating, super.key});

  final double rating;

  @override
  Widget build(BuildContext context) {
    final value = rating.toStringAsFixed(1);
    return Semantics(
      label: context.l10n.ratingLabel(value),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: 16, color: context.colors.rating),
          SizedBox(width: context.spacing.xxs),
          Text(value, style: context.textTheme.labelMedium),
        ],
      ),
    );
  }
}

/// Sliver grid of [ProductCard]s with responsive columns.
class SliverProductGrid extends StatelessWidget {
  const SliverProductGrid({required this.products, super.key});

  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return SliverPadding(
      padding: EdgeInsets.all(spacing.lg),
      sliver: SliverGrid.builder(
        gridDelegate: productGridDelegate(context),
        itemCount: products.length,
        itemBuilder: (context, index) => ProductCard(
          key: ValueKey(products[index].id),
          product: products[index],
        ),
      ),
    );
  }
}
