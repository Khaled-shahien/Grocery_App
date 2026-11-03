import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/presentation/load_state.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/core/widgets/state_views.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';
import 'package:grocery_app/features/catalog/presentation/cubit/catalog_cubits.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/category_widgets.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(context.read<CatalogCubit>().ensureLoaded());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.categoriesTitle),
        actions: [
          IconButton(
            tooltip: l10n.searchTitle,
            onPressed: () => context.push(AppRoutes.search),
            icon: const Icon(Icons.search_rounded),
          ),
        ],
      ),
      body: BlocConsumer<CatalogCubit, LoadState<Catalog>>(
        listenWhen: (previous, current) =>
            current.failure != null && current.hasData,
        listener: (context, state) => ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(state.failure!.message(l10n)))),
        builder: (context, state) {
          final catalog = state.data;
          if (catalog == null) {
            return switch (state.status) {
              LoadStatus.failure => ErrorView(
                failure: state.failure!,
                onRetry: context.read<CatalogCubit>().retry,
              ),
              _ => const _CategoriesSkeleton(),
            };
          }
          return RefreshIndicator(
            onRefresh: context.read<CatalogCubit>().refresh,
            child: _CategoriesGrid(categories: catalog.categories),
          );
        },
      ),
    );
  }
}

class _CategoriesGrid extends StatelessWidget {
  const _CategoriesGrid({required this.categories});

  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(spacing.lg),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 200,
        mainAxisSpacing: spacing.md,
        crossAxisSpacing: spacing.md,
        mainAxisExtent: 120 + 48 * textScale,
      ),
      itemCount: categories.length,
      itemBuilder: (context, index) => CategoryTile(
        key: ValueKey(categories[index].id),
        category: categories[index],
      ),
    );
  }
}

class _CategoriesSkeleton extends StatelessWidget {
  const _CategoriesSkeleton();

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return Semantics(
      label: context.l10n.loading,
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.all(spacing.lg),
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200,
          mainAxisSpacing: spacing.md,
          crossAxisSpacing: spacing.md,
          mainAxisExtent: 168,
        ),
        itemCount: 8,
        itemBuilder: (_, _) => SkeletonBox(radius: spacing.radiusLg),
      ),
    );
  }
}
