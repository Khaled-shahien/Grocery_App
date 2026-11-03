import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';
import 'package:grocery_app/features/favorites/presentation/cubit/favorites_cubit.dart';

/// Heart toggle bound to [FavoritesCubit]. Rebuilds only when this
/// product's favorite state changes.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({required this.product, this.filled = true, super.key});

  final Product product;

  /// Draws a surface-colored circle behind the icon (for use over images).
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return BlocSelector<FavoritesCubit, FavoritesState, bool>(
      selector: (state) => state.contains(product.id),
      builder: (context, isFavorite) {
        final tooltip = isFavorite
            ? l10n.removeFromFavorites
            : l10n.addToFavorites;
        return IconButton(
          tooltip: tooltip,
          isSelected: isFavorite,
          style: filled
              ? IconButton.styleFrom(
                  backgroundColor: scheme.surface.withValues(alpha: 0.92),
                )
              : null,
          onPressed: () {
            unawaited(HapticFeedback.lightImpact());
            final cubit = context.read<FavoritesCubit>();
            if (cubit.toggle(product) == false) {
              final name = product.localizedName(context.languageCode);
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(l10n.removedFromFavorites(name)),
                    // Action snackbars stay up only for screen-reader users.
                    persist: MediaQuery.accessibleNavigationOf(context),
                    action: SnackBarAction(
                      label: l10n.undo,
                      onPressed: () => cubit.restore(product),
                    ),
                  ),
                );
            }
          },
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Icon(
              isFavorite ? Icons.favorite_rounded : Icons.favorite_border,
              key: ValueKey(isFavorite),
              color: isFavorite ? scheme.error : scheme.onSurfaceVariant,
            ),
          ),
        );
      },
    );
  }
}

/// "+" button that adds one unit and shows the current quantity badge.
class AddToCartButton extends StatelessWidget {
  const AddToCartButton({required this.product, super.key});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = product.localizedName(context.languageCode);
    return BlocSelector<CartCubit, CartState, int>(
      selector: (state) => state.cart.quantityOf(product.id),
      builder: (context, quantity) {
        return Badge.count(
          count: quantity,
          isLabelVisible: quantity > 0,
          child: IconButton.filled(
            tooltip: l10n.addToCartSemantic(name),
            onPressed: quantity >= CartItem.maxQuantity
                ? null
                : () => addToCartWithFeedback(context, product),
            icon: const Icon(Icons.add_shopping_cart_rounded),
          ),
        );
      },
    );
  }
}

/// Adds [product] and confirms with haptics and a snackbar that links to
/// the cart.
void addToCartWithFeedback(BuildContext context, Product product) {
  final l10n = context.l10n;
  final name = product.localizedName(context.languageCode);
  final outcome = context.read<CartCubit>().add(product);
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  switch (outcome) {
    case AddToCartOutcome.added:
      unawaited(HapticFeedback.mediumImpact());
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.addedToCart(name)),
          duration: const Duration(seconds: 2),
          // Action snackbars stay up only for screen-reader users.
          persist: MediaQuery.accessibleNavigationOf(context),
          action: SnackBarAction(
            label: l10n.viewCart,
            onPressed: () => context.go(AppRoutes.cart),
          ),
        ),
      );
    case AddToCartOutcome.limitReached:
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.maxQuantityReached(CartItem.maxQuantity))),
      );
    case AddToCartOutcome.signedOut:
      context.go(AppRoutes.login);
    case AddToCartOutcome.notReady:
      // The cart loads within moments of sign-in; ignore the early tap.
      break;
  }
}
