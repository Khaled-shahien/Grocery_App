import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/widgets/state_views.dart';
import 'package:grocery_app/features/catalog/presentation/latest_products.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/product_card.dart';
import 'package:grocery_app/features/favorites/presentation/cubit/favorites_cubit.dart';

/// Favorites grid. Hearts here and everywhere else read the same cubit, so
/// removing an item updates every screen at once.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final latest = watchLatestProducts(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.favoritesTitle)),
      body: BlocBuilder<FavoritesCubit, FavoritesState>(
        builder: (context, state) {
          final page = switch (state.status) {
            FavoritesStatus.loading => const ProductGridSkeleton(),
            FavoritesStatus.failure => ErrorView(
              failure: state.failure!,
              onRetry: context.read<FavoritesCubit>().retry,
            ),
            FavoritesStatus.ready when state.favorites.isEmpty => EmptyView(
              icon: Icons.favorite_border_rounded,
              title: l10n.favoritesEmptyTitle,
              message: l10n.favoritesEmptyBody,
              action: FilledButton(
                onPressed: () => context.go(AppRoutes.home),
                child: Text(l10n.browseProducts),
              ),
            ),
            FavoritesStatus.ready => CustomScrollView(
              slivers: [
                SliverProductGrid(
                  products: [
                    for (final product in state.favorites)
                      latest[product.id] ?? product,
                  ],
                ),
              ],
            ),
          };
          if (state.waitingCount == 0) return page;
          return Column(
            children: [
              RetryCard(
                message: l10n.cartWaiting(state.waitingCount),
                onRetry: context.read<FavoritesCubit>().moveGuestFavorites,
              ),
              Expanded(child: page),
            ],
          );
        },
      ),
    );
  }
}
