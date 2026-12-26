import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/sharing/text_sharer.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/core/widgets/price_text.dart';
import 'package:grocery_app/core/widgets/quantity_stepper.dart';
import 'package:grocery_app/core/widgets/snack_bars.dart';
import 'package:grocery_app/core/widgets/state_views.dart';
import 'package:grocery_app/features/cart/domain/entities/shopping_list.dart';
import 'package:grocery_app/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:grocery_app/features/cart/presentation/shopping_list_text.dart';
import 'package:grocery_app/features/catalog/presentation/latest_products.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/category_widgets.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/product_card.dart';

/// The cart as a shopping list: ordered the way a shop is laid out, with a
/// box to tick for everything that is in the basket.
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.watch<CartCubit>().state;
    final latest = watchLatestProducts(context);
    final list = ShoppingList.of(
      state.cart,
      ticked: state.ticked,
      productOf: (id) => latest[id],
    );
    final showList = state.status == CartStatus.ready && list.lineCount > 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.cartTitle),
        actions: [if (showList) _ShareButton(list: list)],
      ),
      body: _WithWaiting(
        count: state.waitingCount,
        child: switch (state.status) {
          CartStatus.loading => const LoadingView(),
          CartStatus.failure => ErrorView(
            failure: state.failure!,
            onRetry: context.read<CartCubit>().retry,
          ),
          CartStatus.ready when !showList => EmptyView(
            icon: Icons.shopping_basket_outlined,
            title: l10n.cartEmptyTitle,
            message: l10n.cartEmptyBody,
            action: FilledButton(
              onPressed: () => context.go(AppRoutes.home),
              child: Text(l10n.browseProducts),
            ),
          ),
          CartStatus.ready => _ShoppingListView(list: list),
        },
      ),
      bottomNavigationBar: showList ? _ListSummary(list: list) : null,
    );
  }
}

/// Says so while products from before signing in still have to reach the
/// account. Without it they would seem to be gone.
class _WithWaiting extends StatelessWidget {
  const _WithWaiting({required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (count == 0) return child;
    return Column(
      children: [
        RetryCard(
          message: context.l10n.cartWaiting(count),
          onRetry: context.read<CartCubit>().moveGuestCart,
        ),
        Expanded(child: child),
      ],
    );
  }
}

class _ShareButton extends StatelessWidget {
  const _ShareButton({required this.list});

  final ShoppingList list;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.l10n.shareList,
      icon: Icon(Icons.adaptive.share_rounded),
      onPressed: () {
        final box = context.findRenderObject() as RenderBox?;
        unawaited(
          context.read<TextSharer>().share(
            shoppingListText(context.l10n, list, context.languageCode),
            origin: box == null
                ? null
                : box.localToGlobal(Offset.zero) & box.size,
          ),
        );
      },
    );
  }
}

class _ShoppingListView extends StatelessWidget {
  const _ShoppingListView({required this.list});

  final ShoppingList list;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: EdgeInsets.only(bottom: spacing.lg),
          children: [
            _Progress(list: list),
            for (final section in list.sections) ...[
              _SectionTitle(categoryId: section.categoryId),
              for (final line in section.lines) _Line(line: line),
            ],
            if (list.picked.isNotEmpty) ...[
              _SectionTitle(title: l10n.cartInBasket),
              for (final line in list.picked) _Line(line: line),
            ],
            Padding(
              padding: EdgeInsets.fromLTRB(
                spacing.lg,
                spacing.lg,
                spacing.lg,
                0,
              ),
              child: Text(
                l10n.pricesDisclaimer,
                style: context.textTheme.bodySmall?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.list});

  final ShoppingList list;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final share = list.picked.length / list.lineCount;
    final label = list.isComplete
        ? l10n.cartAllPicked
        : l10n.cartPicked(list.picked.length, list.lineCount);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        spacing.lg,
        spacing.sm,
        spacing.lg,
        spacing.xs,
      ),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: context.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: spacing.sm),
            ExcludeSemantics(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: share),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(spacing.radiusSm),
                  backgroundColor: context.colorScheme.surfaceContainerHighest,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({this.categoryId, this.title});

  /// Titles a part of the shop, unless there is a [title].
  final String? categoryId;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        spacing.lg,
        spacing.lg,
        spacing.lg,
        spacing.xs,
      ),
      child: Semantics(
        header: true,
        child: Text(
          title ?? categoryLabel(context.l10n, categoryId ?? ''),
          style: context.textTheme.titleSmall?.copyWith(
            color: context.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  _Line({required this.line}) : super(key: ValueKey(line.item.productId));

  final ShoppingLine line;

  void _remove(BuildContext context) {
    final undo = context.read<CartCubit>().remove(line.item.productId);
    if (undo == null) return;
    unawaited(HapticFeedback.mediumImpact());
    showUndoSnackBar(
      context,
      context.l10n.removedFromCart(line.localizedName(context.languageCode)),
      undo,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Dismissible(
      key: ValueKey(line.item.productId),
      // endToStart follows the text direction, so it mirrors in RTL.
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _remove(context),
      background: ColoredBox(
        color: scheme.errorContainer,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            padding: EdgeInsetsDirectional.only(end: context.spacing.xl),
            child: Icon(
              Icons.delete_outline_rounded,
              color: scheme.onErrorContainer,
            ),
          ),
        ),
      ),
      child: line.isTicked
          ? _PickedTile(line: line)
          : _MissingTile(line: line, onRemove: () => _remove(context)),
    );
  }
}

class _TickBox extends StatelessWidget {
  const _TickBox({required this.line});

  final ShoppingLine line;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = line.localizedName(context.languageCode);
    // On its own, or it would swallow the name and price next to it.
    return Semantics(
      container: true,
      child: Checkbox(
        value: line.isTicked,
        semanticLabel: line.isTicked
            ? l10n.untickItem(name)
            : l10n.tickItem(name),
        shape: const CircleBorder(),
        onChanged: (_) {
          unawaited(HapticFeedback.lightImpact());
          context.read<CartCubit>().toggleTicked(line.item.productId);
        },
      ),
    );
  }
}

/// Something still to find: picture, price and quantity.
class _MissingTile extends StatelessWidget {
  const _MissingTile({required this.line, required this.onRemove});

  final ShoppingLine line;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final item = line.item;
    final name = line.localizedName(context.languageCode);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        spacing.xs,
        spacing.sm,
        spacing.lg,
        spacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TickBox(line: line),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(spacing.radiusMd),
              child: SizedBox.square(
                dimension: 64,
                child: ProductImage(
                  url: line.product?.imageUrl ?? item.imageUrl,
                  categoryId: line.categoryId,
                ),
              ),
            ),
          ),
          SizedBox(width: spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: context.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                PriceText(
                  price: line.unitPrice,
                  unit: line.product?.unit ?? item.unit,
                  style: context.textTheme.bodyMedium,
                ),
                if (line.priceChange == PriceChange.up)
                  Text(
                    l10n.priceWentUp(
                      item.unitPrice.format(context.languageCode),
                    ),
                    style: context.textTheme.bodySmall?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                SizedBox(height: spacing.sm),
                Wrap(
                  spacing: spacing.md,
                  runSpacing: spacing.sm,
                  alignment: WrapAlignment.spaceBetween,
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
                      line.lineTotal.format(context.languageCode),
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

/// Something in the basket: only enough to recognize it or put it back.
class _PickedTile extends StatelessWidget {
  const _PickedTile({required this.line});

  final ShoppingLine line;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final color = context.colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: () => context.read<CartCubit>().toggleTicked(line.item.productId),
      excludeFromSemantics: true,
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          spacing.xs,
          spacing.xs,
          spacing.lg,
          spacing.xs,
        ),
        child: Row(
          children: [
            _TickBox(line: line),
            Expanded(
              child: Text(
                context.l10n.shareListLine(
                  line.localizedName(context.languageCode),
                  line.item.quantity,
                ),
                style: context.textTheme.bodyLarge?.copyWith(
                  color: color,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: color,
                ),
              ),
            ),
            SizedBox(width: spacing.md),
            Text(
              line.lineTotal.format(context.languageCode),
              style: context.textTheme.bodyMedium?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListSummary extends StatelessWidget {
  const _ListSummary({required this.list});

  final ShoppingList list;

  void _finish(BuildContext context) {
    final count = list.picked.length;
    final undo = context.read<CartCubit>().removeTicked();
    if (undo == null) return;
    unawaited(HapticFeedback.mediumImpact());
    showUndoSnackBar(context, context.l10n.cartFinished(count), undo);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    return Material(
      elevation: 8,
      color: context.colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.lg,
                vertical: spacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MergeSemantics(
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: spacing.md,
                      children: [
                        Text(l10n.total, style: context.textTheme.titleMedium),
                        Text(
                          list.total.format(context.languageCode),
                          style: context.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (list.picked.isNotEmpty) ...[
                    SizedBox(height: spacing.md),
                    FilledButton.icon(
                      onPressed: () => _finish(context),
                      icon: const Icon(Icons.check_rounded),
                      label: Text(l10n.cartFinish),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
