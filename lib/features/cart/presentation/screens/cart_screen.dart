import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/core/widgets/app_network_image.dart';
import 'package:grocery_app/core/widgets/price_text.dart';
import 'package:grocery_app/core/widgets/quantity_stepper.dart';
import 'package:grocery_app/core/widgets/state_views.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/cart/presentation/cubit/cart_cubit.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<CartCubit, CartState>(
      listenWhen: (previous, current) =>
          current.syncFailureCount != previous.syncFailureCount,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.cartSyncError))),
      builder: (context, state) {
        final cart = state.cart;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              cart.isEmpty
                  ? l10n.cartTitle
                  : '${l10n.cartTitle} (${l10n.cartItemCount(cart.unitCount)})',
            ),
          ),
          body: switch (state.status) {
            CartStatus.loading || CartStatus.signedOut => const LoadingView(),
            CartStatus.failure => ErrorView(
              failure: state.failure!,
              onRetry: context.read<CartCubit>().retry,
            ),
            CartStatus.ready when cart.isEmpty => EmptyView(
              icon: Icons.shopping_bag_outlined,
              title: l10n.cartEmptyTitle,
              message: l10n.cartEmptyBody,
              action: FilledButton(
                onPressed: () => context.go(AppRoutes.home),
                child: Text(l10n.browseProducts),
              ),
            ),
            CartStatus.ready => _CartList(cart: cart),
          },
          bottomNavigationBar: state.status == CartStatus.ready && !cart.isEmpty
              ? _CartSummary(cart: cart)
              : null,
        );
      },
    );
  }
}

class _CartList extends StatelessWidget {
  const _CartList({required this.cart});

  final Cart cart;

  void _remove(BuildContext context, CartItem item) {
    final l10n = context.l10n;
    final cubit = context.read<CartCubit>();
    final removed = cubit.remove(item.productId);
    if (removed == null) return;
    unawaited(HapticFeedback.mediumImpact());
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            l10n.removedFromCart(removed.localizedName(context.languageCode)),
          ),
          // Action snackbars stay up only for screen-reader users.
          persist: MediaQuery.accessibleNavigationOf(context),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => cubit.restore(removed),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return ListView.separated(
      padding: EdgeInsets.symmetric(vertical: spacing.sm),
      itemCount: cart.items.length,
      separatorBuilder: (_, _) =>
          const Divider(height: 1, indent: 16, endIndent: 16),
      itemBuilder: (context, index) {
        final item = cart.items[index];
        return Dismissible(
          key: ValueKey(item.productId),
          // endToStart follows the text direction, so it mirrors in RTL.
          direction: DismissDirection.endToStart,
          onDismissed: (_) => _remove(context, item),
          background: ColoredBox(
            color: context.colorScheme.errorContainer,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: EdgeInsetsDirectional.only(end: spacing.xl),
                child: Icon(
                  Icons.delete_outline_rounded,
                  color: context.colorScheme.onErrorContainer,
                ),
              ),
            ),
          ),
          child: _CartLineTile(
            item: item,
            onRemove: () => _remove(context, item),
          ),
        );
      },
    );
  }
}

class _CartLineTile extends StatelessWidget {
  const _CartLineTile({required this.item, required this.onRemove});

  final CartItem item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final name = item.localizedName(context.languageCode);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.lg,
        vertical: spacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(spacing.radiusMd),
            child: SizedBox.square(
              dimension: 72,
              child: AppNetworkImage(url: item.imageUrl),
            ),
          ),
          SizedBox(width: spacing.md),
          Expanded(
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
                SizedBox(height: spacing.xxs),
                PriceText(price: item.unitPrice, unit: item.unit),
                SizedBox(height: spacing.sm),
                Wrap(
                  spacing: spacing.md,
                  runSpacing: spacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    QuantityStepper(
                      quantity: item.quantity,
                      itemName: name,
                      onChanged: (value) => context
                          .read<CartCubit>()
                          .setQuantity(item.productId, value),
                      onRemove: onRemove,
                    ),
                    Text(
                      item.lineTotal.format(context.languageCode),
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartSummary extends StatelessWidget {
  const _CartSummary({required this.cart});

  final Cart cart;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    return Material(
      elevation: 8,
      color: context.colorScheme.surfaceContainer,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            spacing.lg,
            spacing.md,
            spacing.lg,
            spacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.subtotal,
                      style: context.textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    cart.subtotal.format(context.languageCode),
                    style: context.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Text(
                l10n.pricesDisclaimer,
                style: context.textTheme.bodySmall?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: spacing.md),
              FilledButton(
                onPressed: () => _showCheckoutUnavailable(context),
                child: Text(l10n.checkout),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// No real checkout exists yet (D-13, D-20); say so instead of a dead
  /// button.
  void _showCheckoutUnavailable(BuildContext context) {
    final l10n = context.l10n;
    unawaited(
      context.read<AnalyticsService>().logBeginCheckout(
        itemCount: cart.unitCount,
        subtotalMinor: cart.subtotal.minor,
      ),
    );
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              context.spacing.xl,
              0,
              context.spacing.xl,
              context.spacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.schedule_rounded,
                  size: 48,
                  color: context.colorScheme.primary,
                ),
                SizedBox(height: context.spacing.md),
                Text(
                  l10n.checkoutUnavailableTitle,
                  textAlign: TextAlign.center,
                  style: context.textTheme.titleLarge,
                ),
                SizedBox(height: context.spacing.sm),
                Text(
                  l10n.checkoutUnavailableBody,
                  textAlign: TextAlign.center,
                  style: context.textTheme.bodyMedium,
                ),
                SizedBox(height: context.spacing.xl),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.ok),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
