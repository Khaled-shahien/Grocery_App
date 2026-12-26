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

/// The quiet background that marks a part of the shop, wherever it appears.
Color categoryTint(BuildContext context, String categoryId) {
  final colors = context.colors;
  return switch (categoryId) {
    CategoryIds.fruits || CategoryIds.oats => colors.peach,
    CategoryIds.vegetables || CategoryIds.rice => colors.leaf,
    CategoryIds.mushroom || CategoryIds.bread => colors.sand,
    CategoryIds.dairy || CategoryIds.egg => colors.sky,
    _ => context.colorScheme.surfaceContainerHigh,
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
      color: categoryTint(context, category.id),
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

/// Picture and name of a category in the row on the home page.
class CategoryShortcut extends StatelessWidget {
  const CategoryShortcut({required this.category, super.key});

  final Category category;

  /// Room for the longest name at the present text size.
  static double widthOf(BuildContext context) =>
      64 + 24 * MediaQuery.textScalerOf(context).scale(1);

  static double heightOf(BuildContext context) =>
      76 + 24 * MediaQuery.textScalerOf(context).scale(1);

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return SizedBox(
      width: widthOf(context),
      child: InkWell(
        borderRadius: BorderRadius.circular(spacing.radiusLg),
        onTap: () => context.push(AppRoutes.category(category.id)),
        child: Semantics(
          button: true,
          child: Column(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: categoryTint(context, category.id),
                  borderRadius: BorderRadius.circular(spacing.radiusLg),
                ),
                child: Padding(
                  padding: EdgeInsets.all(spacing.lg),
                  child: SvgPicture.asset(
                    categoryIcon(category.id),
                    width: 36,
                    height: 36,
                  ),
                ),
              ),
              SizedBox(height: spacing.xs),
              Text(
                categoryLabel(context.l10n, category.id),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
