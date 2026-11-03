import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';

/// Localized name for a category key from the API.
String categoryLabel(AppLocalizations l10n, String categoryId) {
  return switch (categoryId) {
    CategoryIds.fruits => l10n.categoryFruits,
    CategoryIds.vegetables => l10n.categoryVegetables,
    CategoryIds.mushroom => l10n.categoryMushroom,
    CategoryIds.dairy => l10n.categoryDairy,
    CategoryIds.oats => l10n.categoryOats,
    CategoryIds.bread => l10n.categoryBread,
    CategoryIds.rice => l10n.categoryRice,
    CategoryIds.egg => l10n.categoryEgg,
    _ => l10n.categoryOther,
  };
}

String categoryIcon(String categoryId) {
  const base = 'assets/images';
  return switch (categoryId) {
    CategoryIds.fruits => '$base/fruits_icon.svg',
    CategoryIds.vegetables => '$base/vegetables_icon.svg',
    CategoryIds.mushroom => '$base/mushrooms_icon.svg',
    CategoryIds.dairy => '$base/milk_carton_icon.svg',
    CategoryIds.oats => '$base/noodles_bowl_icon.svg',
    CategoryIds.bread => '$base/pancakes_icon.svg',
    CategoryIds.rice => '$base/rice_bowl_icon.svg',
    CategoryIds.egg => '$base/eges_basket_icon.svg',
    _ => '$base/vegetables_icon.svg',
  };
}

/// Grid tile on the categories screen.
class CategoryTile extends StatelessWidget {
  const CategoryTile({required this.category, super.key});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final label = categoryLabel(l10n, category.id);
    final count = l10n.productCount(category.productCount);
    return Card(
      child: InkWell(
        onTap: () => context.push(AppRoutes.category(category.id)),
        child: Semantics(
          button: true,
          label: '$label, $count',
          excludeSemantics: true,
          child: Padding(
            padding: EdgeInsets.all(spacing.md),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  categoryIcon(category.id),
                  height: 56,
                  width: 56,
                ),
                SizedBox(height: spacing.sm),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  count,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact horizontal chip used on the home screen.
class CategoryChip extends StatelessWidget {
  const CategoryChip({required this.category, super.key});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final label = categoryLabel(context.l10n, category.id);
    return ActionChip(
      avatar: SvgPicture.asset(categoryIcon(category.id), width: 24),
      label: Text(label),
      onPressed: () => context.push(AppRoutes.category(category.id)),
    );
  }
}
