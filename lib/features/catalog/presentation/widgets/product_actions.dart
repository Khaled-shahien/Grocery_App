import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/core/widgets/quantity_stepper.dart';
import 'package:grocery_app/core/widgets/snack_bars.dart';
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

  void _toggle(BuildContext context, {required bool isFavorite}) {
    unawaited(HapticFeedback.lightImpact());
    final cubit = context.read<FavoritesCubit>();
    if (!isFavorite) {
      cubit.add(product);
      return;
    }
    final undo = cubit.remove(product.id);
    if (undo == null) return;
    showUndoSnackBar(
      context,
      context.l10n.removedFromFavorites(
        product.localizedName(context.languageCode),
      ),
      undo,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final name = product.localizedName(context.languageCode);
    return BlocSelector<FavoritesCubit, FavoritesState, bool>(
      selector: (state) => state.contains(product.id),
      builder: (context, isFavorite) => IconButton(
        tooltip: isFavorite
            ? l10n.removeFromFavorites(name)
            : l10n.addToFavorites(name),
        isSelected: isFavorite,
        style: filled
            ? IconButton.styleFrom(
                backgroundColor: scheme.surface.withValues(alpha: 0.92),
              )
            : null,
        onPressed: () => _toggle(context, isFavorite: isFavorite),
        icon: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Icon(
            isFavorite ? Icons.favorite_rounded : Icons.favorite_border,
            key: ValueKey(isFavorite),
            color: isFavorite ? scheme.error : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// "Add" that turns into `[-] 2 [+]` once the product is in the cart, so the
/// quantity can be set in place, without opening the cart.
class CartQuantityControl extends StatelessWidget {
  const CartQuantityControl({
    required this.product,
    this.prominent = false,
    super.key,
  });

  final Product product;

  /// The one main button of a page, instead of one of many in a grid.
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = product.localizedName(context.languageCode);
    final (ready, quantity) = context.select(
      (CartCubit cubit) => (
        cubit.state.status != CartStatus.loading,
        cubit.state.cart.quantityOf(product.id),
      ),
    );
    if (quantity > 0) {
      final cart = context.read<CartCubit>();
      return QuantityStepper(
        expand: true,
        quantity: quantity,
        itemName: name,
        onChanged: (value) => value > quantity
            ? addToCart(context, product)
            : cart.setQuantity(product.id, value),
        onRemove: () => cart.remove(product.id),
      );
    }

    final onPressed = ready
        ? () {
            unawaited(HapticFeedback.mediumImpact());
            addToCart(context, product);
          }
        : null;
    if (prominent) {
      return FilledButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.add_shopping_cart_rounded),
        label: Text(l10n.addToCart),
      );
    }
    return Semantics(
      button: true,
      enabled: ready,
      label: l10n.addToCartSemantic(name),
      excludeSemantics: true,
      onTap: onPressed,
      child: FilledButton.tonalIcon(
        style: FilledButton.styleFrom(
          minimumSize: Size.fromHeight(context.spacing.minTapTarget),
          padding: EdgeInsets.symmetric(horizontal: context.spacing.sm),
          shape: const StadiumBorder(),
        ),
        onPressed: onPressed,
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.add, maxLines: 1),
      ),
    );
  }
}

/// Adds one of [product]. Success needs no message: the control itself and
/// the number on the cart tab show it.
void addToCart(BuildContext context, Product product) {
  final l10n = context.l10n;
  final cart = context.read<CartCubit>();
  switch (cart.add(product)) {
    case AddToCartOutcome.added:
      break;
    case AddToCartOutcome.limitReached:
      showSnackBar(context, l10n.maxQuantityReached(CartItem.maxQuantity));
    case AddToCartOutcome.notReady:
      cart.retry();
      showSnackBar(context, l10n.cartLoadError);
  }
}
