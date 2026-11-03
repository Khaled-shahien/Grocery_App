import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/presentation/load_state.dart';
import 'package:grocery_app/core/widgets/state_views.dart';
import 'package:grocery_app/features/catalog/domain/product_query.dart';
import 'package:grocery_app/features/catalog/presentation/cubit/catalog_cubits.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/product_card.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/sort_button.dart';
import 'package:grocery_app/features/home/domain/entities/home_feed.dart';
import 'package:grocery_app/features/home/presentation/cubit/home_cubit.dart';

/// All trending deals, sortable. Uses the already-loaded home feed.
class TrendingDealsScreen extends StatelessWidget {
  const TrendingDealsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProductQueryCubit(),
      child: const _TrendingDealsView(),
    );
  }
}

class _TrendingDealsView extends StatefulWidget {
  const _TrendingDealsView();

  @override
  State<_TrendingDealsView> createState() => _TrendingDealsViewState();
}

class _TrendingDealsViewState extends State<_TrendingDealsView> {
  @override
  void initState() {
    super.initState();
    unawaited(context.read<HomeCubit>().ensureLoaded());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sort = context.select<ProductQueryCubit, ProductSort>(
      (cubit) => cubit.state.sort,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.trendingDealsTitle),
        actions: [
          SortButton(
            value: sort,
            onSelected: context.read<ProductQueryCubit>().setSort,
          ),
        ],
      ),
      body: BlocBuilder<HomeCubit, LoadState<HomeFeed>>(
        builder: (context, state) {
          final feed = state.data;
          if (feed == null) {
            return state.status == LoadStatus.failure
                ? ErrorView(
                    failure: state.failure!,
                    onRetry: context.read<HomeCubit>().retry,
                  )
                : const ProductGridSkeleton();
          }
          if (feed.deals.isEmpty) {
            return EmptyView(
              icon: Icons.local_offer_outlined,
              title: l10n.categoryEmpty,
            );
          }
          return RefreshIndicator(
            onRefresh: context.read<HomeCubit>().refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverProductGrid(
                  products: queryProducts(feed.deals, sort: sort),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
