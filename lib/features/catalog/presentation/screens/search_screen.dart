import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/core/presentation/load_state.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/core/widgets/state_views.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';
import 'package:grocery_app/features/catalog/domain/product_query.dart';
import 'package:grocery_app/features/catalog/presentation/cubit/catalog_cubits.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/category_widgets.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/product_card.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/sort_button.dart';

/// Debounced search across the whole catalog with category filter chips
/// and sorting. Arabic and English names are both matched.
class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          ProductQueryCubit(analytics: context.read<AnalyticsService>()),
      child: const _SearchView(),
    );
  }
}

class _SearchView extends StatefulWidget {
  const _SearchView();

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(context.read<CatalogCubit>().ensureLoaded());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final queryCubit = context.read<ProductQueryCubit>();
    final query = context.watch<ProductQueryCubit>().state;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: queryCubit.setQuery,
          decoration: InputDecoration(
            hintText: l10n.searchHint,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            suffixIcon: ValueListenableBuilder(
              valueListenable: _controller,
              builder: (context, value, _) => value.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: l10n.clearSearch,
                      onPressed: () {
                        _controller.clear();
                        queryCubit.clearQuery();
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
        ),
        actions: [
          SortButton(value: query.sort, onSelected: queryCubit.setSort),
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
          final results = queryProducts(
            catalog.allProducts,
            query: query.query,
            sort: query.sort,
            categoryId: query.categoryId,
          );
          return CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 56,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(horizontal: spacing.lg),
                    children: [
                      for (final id in [
                        null,
                        ...catalog.categories.map((c) => c.id),
                      ])
                        Padding(
                          padding: EdgeInsetsDirectional.only(end: spacing.sm),
                          child: FilterChip(
                            label: Text(
                              id == null
                                  ? l10n.filterAll
                                  : categoryLabel(l10n, id),
                            ),
                            selected: query.categoryId == id,
                            onSelected: (_) => queryCubit.setCategory(id),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (results.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyView(
                    icon: Icons.search_off_rounded,
                    title: query.query.isEmpty
                        ? l10n.searchPrompt
                        : l10n.searchNoResults(query.query),
                    action: FilledButton.tonal(
                      onPressed: () {
                        _controller.clear();
                        queryCubit
                          ..clearQuery()
                          ..setCategory(null);
                      },
                      child: Text(l10n.searchShowAll),
                    ),
                  ),
                )
              else
                SliverProductGrid(products: results),
            ],
          );
        },
      ),
    );
  }
}
