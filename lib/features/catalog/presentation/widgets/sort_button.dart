import 'package:flutter/material.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/features/catalog/domain/product_query.dart';

String sortLabel(AppLocalizations l10n, ProductSort sort) => switch (sort) {
  ProductSort.relevance => l10n.sortRelevance,
  ProductSort.priceLowHigh => l10n.sortPriceLowHigh,
  ProductSort.priceHighLow => l10n.sortPriceHighLow,
  ProductSort.rating => l10n.sortRating,
  ProductSort.discount => l10n.sortDiscount,
};

/// App-bar action that opens the sort menu.
class SortButton extends StatelessWidget {
  const SortButton({required this.value, required this.onSelected, super.key});

  final ProductSort value;
  final ValueChanged<ProductSort> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopupMenuButton<ProductSort>(
      tooltip: l10n.sortLabel,
      icon: const Icon(Icons.sort_rounded),
      initialValue: value,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final sort in ProductSort.values)
          CheckedPopupMenuItem(
            value: sort,
            checked: sort == value,
            child: Text(sortLabel(l10n, sort)),
          ),
      ],
    );
  }
}
