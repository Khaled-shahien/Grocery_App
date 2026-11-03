import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/presentation/load_state.dart';
import 'package:grocery_app/core/widgets/state_views.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';
import 'package:grocery_app/features/catalog/domain/product_query.dart';
import 'package:grocery_app/features/catalog/presentation/cubit/catalog_cubits.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/category_widgets.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/product_card.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/sort_button.dart';

/// Products of one category, sortable. Reuses the shared catalog, so
/// opening a category no longer downloads the whole catalog again (M-04).
class CategoryProductsScreen extends StatelessWidget {
  const CategoryProductsScreen({required this.categoryId, super.key});

  final String categoryId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProductQueryCubit(categoryId: categoryId),
      child: _CategoryProductsView(categoryId: categoryId),
    );
  }
}

class _CategoryProductsView extends StatefulWidget {
  const _CategoryProductsView({required this.categoryId});

  final String categoryId;

  @override
  State<_CategoryProductsView> createState() => _CategoryProductsViewState();
}

class _CategoryProductsViewState extends State<_CategoryProductsView> {
  @override
  void initState() {
    super.initState();
    unawaited(context.read<CatalogCubit>().ensureLoaded());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final query = context.watch<ProductQueryCubit>().state;
    return Scaffold(
      appBar: AppBar(
        title: Text(categoryLabel(l10n, widget.categoryId)),
        actions: [
          SortButton(
            value: query.sort,
            onSelected: context.read<ProductQueryCubit>().setSort,
          ),
        ],
      ),
      body: BlocBuilder<CatalogCubit, LoadState<Catalog>>(
        builder: (context, state) {
          final catalog = state.data;
          if (catalog == null) {
            return state.status == LoadStatus.failure
                ? ErrorView(
                    failure: state.failure!,
                    onRetry: context.read<CatalogCubit>().retry,
                  )
                : const ProductGridSkeleton();
          }
          final products = queryProducts(
            catalog.productsIn(widget.categoryId),
            sort: query.sort,
          );
          if (products.isEmpty) {
            return EmptyView(
              icon: Icons.shopping_basket_outlined,
              title: l10n.categoryEmpty,
            );
          }
          return RefreshIndicator(
            onRefresh: context.read<CatalogCubit>().refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [SliverProductGrid(products: products)],
            ),
          );
        },
      ),
    );
  }
}
