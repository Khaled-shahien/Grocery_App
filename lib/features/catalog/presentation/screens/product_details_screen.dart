import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/core/presentation/load_state.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/core/widgets/app_network_image.dart';
import 'package:grocery_app/core/widgets/price_text.dart';
import 'package:grocery_app/core/widgets/quantity_stepper.dart';
import 'package:grocery_app/core/widgets/state_views.dart';
import 'package:grocery_app/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';
import 'package:grocery_app/features/catalog/presentation/cubit/catalog_cubits.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/category_widgets.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/product_actions.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/product_card.dart';
import 'package:grocery_app/features/home/domain/entities/home_feed.dart';
import 'package:grocery_app/features/home/presentation/cubit/home_cubit.dart';

/// Product details. Opened with the product as route `extra`; on a deep
/// link (no extra) the product is resolved from the catalog / deals caches.
class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({
    required this.productId,
    this.initialProduct,
    super.key,
  });

  final String productId;
  final Product? initialProduct;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.initialProduct == null) {
      unawaited(context.read<CatalogCubit>().ensureLoaded());
      unawaited(context.read<HomeCubit>().ensureLoaded());
    }
    unawaited(
      context.read<AnalyticsService>().logViewItem(productId: widget.productId),
    );
  }

  Product? _resolve(LoadState<Catalog> catalog, LoadState<HomeFeed> home) {
    return widget.initialProduct ??
        catalog.data?.productById(widget.productId) ??
        home.data?.deals.where((p) => p.id == widget.productId).firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogCubit>().state;
    final home = context.watch<HomeCubit>().state;
    final product = _resolve(catalog, home);

    if (product == null) {
      final stillLoading =
          catalog.status == LoadStatus.loading ||
          home.status == LoadStatus.loading;
      return Scaffold(
        appBar: AppBar(),
        body: stillLoading
            ? const LoadingView()
            : catalog.failure != null && !catalog.hasData
            ? ErrorView(
                failure: catalog.failure!,
                onRetry: context.read<CatalogCubit>().retry,
              )
            : const ErrorView(failure: NotFoundFailure()),
      );
    }
    return _ProductDetailsView(product: product);
  }
}

class _ProductDetailsView extends StatelessWidget {
  const _ProductDetailsView({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final name = product.localizedName(context.languageCode);
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 840;

    final image = Hero(
      tag: ProductCard.heroTag(product),
      child: AppNetworkImage(url: product.imageUrl, semanticLabel: name),
    );

    final info = Padding(
      padding: EdgeInsets.all(spacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (product.categoryId != null)
            Text(
              categoryLabel(l10n, product.categoryId!),
              style: context.textTheme.labelLarge?.copyWith(
                color: context.colorScheme.primary,
              ),
            ),
          SizedBox(height: spacing.xs),
          Semantics(
            header: true,
            child: Text(
              name,
              style: context.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (product.nameEn != null &&
              product.nameEn != name &&
              product.name != name)
            Text(product.name, style: context.textTheme.bodyMedium),
          SizedBox(height: spacing.md),
          Wrap(
            spacing: spacing.md,
            runSpacing: spacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (product.rating != null) RatingLabel(rating: product.rating!),
              if (product.hasDiscount)
                DiscountBadge(percent: product.discountPercent),
            ],
          ),
          SizedBox(height: spacing.lg),
          PriceText(
            price: product.price,
            oldPrice: product.oldPrice,
            unit: product.unit,
            axis: Axis.horizontal,
            style: context.textTheme.headlineSmall,
          ),
          SizedBox(height: spacing.sm),
          Text(
            l10n.pricesDisclaimer,
            style: context.textTheme.bodySmall?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        actions: [FavoriteButton(product: product, filled: false)],
      ),
      body: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: AspectRatio(aspectRatio: 1, child: image)),
                Expanded(child: SingleChildScrollView(child: info)),
              ],
            )
          : ListView(
              children: [
                AspectRatio(aspectRatio: 4 / 3, child: image),
                info,
              ],
            ),
      bottomNavigationBar: _AddToCartBar(product: product, name: name),
    );
  }
}

class _AddToCartBar extends StatelessWidget {
  const _AddToCartBar({required this.product, required this.name});

  final Product product;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final quantity = context.select<CartCubit, int>(
      (cubit) => cubit.state.cart.quantityOf(product.id),
    );
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          spacing.lg,
          spacing.sm,
          spacing.lg,
          spacing.md,
        ),
        child: quantity == 0
            ? FilledButton.icon(
                onPressed: () => addToCartWithFeedback(context, product),
                icon: const Icon(Icons.add_shopping_cart_rounded),
                label: Text(l10n.addToCart),
              )
            : Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.inCartQuantity(quantity),
                      style: context.textTheme.titleMedium,
                    ),
                  ),
                  QuantityStepper(
                    quantity: quantity,
                    itemName: name,
                    onChanged: (value) => context.read<CartCubit>().setQuantity(
                      product.id,
                      value,
                    ),
                    onRemove: () =>
                        context.read<CartCubit>().remove(product.id),
                  ),
                ],
              ),
      ),
    );
  }
}
