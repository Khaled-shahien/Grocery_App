import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/presentation/load_state.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/core/widgets/section_header.dart';
import 'package:grocery_app/core/widgets/state_views.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';
import 'package:grocery_app/features/cart/domain/entities/shopping_list.dart';
import 'package:grocery_app/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';
import 'package:grocery_app/features/catalog/domain/product_query.dart';
import 'package:grocery_app/features/catalog/presentation/cubit/catalog_cubits.dart';
import 'package:grocery_app/features/catalog/presentation/latest_products.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/category_widgets.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/product_card.dart';
import 'package:grocery_app/features/home/domain/entities/home_feed.dart';
import 'package:grocery_app/features/home/presentation/cubit/home_cubit.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.now = DateTime.now});

  /// Injectable clock for the greeting (tests).
  final DateTime Function() now;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _previewCount = 4;

  @override
  void initState() {
    super.initState();
    unawaited(context.read<HomeCubit>().ensureLoaded());
    unawaited(context.read<CatalogCubit>().ensureLoaded());
  }

  Future<void> _refresh() async {
    await Future.wait([
      context.read<HomeCubit>().refresh(),
      context.read<CatalogCubit>().refresh(),
    ]);
  }

  String _greeting(AppLocalizations l10n) {
    final hour = widget.now().hour;
    if (hour < 12) return l10n.greetingMorning;
    if (hour < 18) return l10n.greetingAfternoon;
    return l10n.greetingEvening;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final home = context.watch<HomeCubit>().state;
    final catalog = context.watch<CatalogCubit>().state;
    // Each part loads and fails on its own; only when both are missing is
    // there nothing to show.
    final nothing =
        !home.hasData &&
        !catalog.hasData &&
        home.status == LoadStatus.failure &&
        catalog.status == LoadStatus.failure;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        edgeOffset: MediaQuery.paddingOf(context).top,
        child: CustomScrollView(
          slivers: [
            const _StatusBarStrip(),
            SliverToBoxAdapter(child: _Header(greeting: _greeting(l10n))),
            const SliverToBoxAdapter(child: _ListCard()),
            if (nothing)
              SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorView(failure: catalog.failure!, onRetry: _refresh),
              )
            else ...[
              ..._categories(l10n, catalog),
              ..._deals(l10n, home),
              if (catalog.data case final data?)
                ..._topRated(l10n, data.allProducts),
              SliverToBoxAdapter(child: SizedBox(height: context.spacing.lg)),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _categories(AppLocalizations l10n, LoadState<Catalog> catalog) {
    final spacing = context.spacing;
    final categories = catalog.data?.categories;
    if (categories == null && catalog.status == LoadStatus.failure) {
      return [
        SliverToBoxAdapter(
          child: _PartFailed(
            message: catalog.failure!.message(l10n),
            onRetry: context.read<CatalogCubit>().retry,
          ),
        ),
      ];
    }
    return [
      SliverToBoxAdapter(
        child: SectionHeader(
          title: l10n.categoriesTitle,
          onSeeAll: () => context.go(AppRoutes.categories),
        ),
      ),
      SliverToBoxAdapter(
        child: SizedBox(
          height: CategoryShortcut.heightOf(context),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: spacing.lg),
            itemCount: categories?.length ?? 5,
            separatorBuilder: (_, _) => SizedBox(width: spacing.sm),
            itemBuilder: (context, index) => categories == null
                ? SkeletonBox(
                    width: CategoryShortcut.widthOf(context),
                    radius: spacing.radiusLg,
                  )
                : CategoryShortcut(category: categories[index]),
          ),
        ),
      ),
    ];
  }

  List<Widget> _deals(AppLocalizations l10n, LoadState<HomeFeed> home) {
    final deals = home.data?.deals;
    if (deals != null && deals.isEmpty) return const [];
    return [
      SliverToBoxAdapter(
        child: SectionHeader(
          title: l10n.trendingDealsTitle,
          onSeeAll: deals == null || deals.length <= _previewCount
              ? null
              : () => context.push(AppRoutes.deals),
        ),
      ),
      if (deals != null)
        SliverProductGrid(products: deals.take(_previewCount).toList())
      else if (home.status == LoadStatus.failure)
        SliverToBoxAdapter(
          child: _PartFailed(
            message: l10n.dealsLoadError,
            onRetry: context.read<HomeCubit>().retry,
          ),
        )
      else
        const SliverToBoxAdapter(
          child: SizedBox(
            height: 560,
            child: ProductGridSkeleton(itemCount: _previewCount),
          ),
        ),
    ];
  }

  List<Widget> _topRated(AppLocalizations l10n, List<Product> products) {
    final rated = queryProducts([
      for (final product in products)
        if (product.rating != null) product,
    ], sort: ProductSort.rating);
    if (rated.isEmpty) return const [];
    return [
      SliverToBoxAdapter(child: SectionHeader(title: l10n.topRatedTitle)),
      SliverProductGrid(products: rated.take(_previewCount).toList()),
    ];
  }
}

/// Greeting and search on the brand color, up to the top of the screen.
/// Keeps the color of the header behind the clock and the battery, so that the
/// page does not scroll through them.
class _StatusBarStrip extends StatelessWidget {
  const _StatusBarStrip();

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return SliverAppBar(
      pinned: true,
      toolbarHeight: 0,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: scheme.primaryContainer,
      systemOverlayStyle: scheme.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.greeting});

  final String greeting;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final scheme = context.colorScheme;
    final name = context.select<SessionCubit, String>(
      (cubit) => cubit.state.displayName,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(spacing.radiusXl),
        ),
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.all(spacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  name.isEmpty
                      ? greeting
                      : l10n.greetingWithName(greeting, name),
                  style: context.textTheme.headlineSmall?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(height: spacing.md),
              _SearchEntry(label: l10n.searchHint),
            ],
          ),
        ),
      ),
    );
  }
}

/// Looks like a search field; opens the search screen.
class _SearchEntry extends StatelessWidget {
  const _SearchEntry({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final scheme = context.colorScheme;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(spacing.radiusXl),
        child: InkWell(
          borderRadius: BorderRadius.circular(spacing.radiusXl),
          onTap: () => context.push(AppRoutes.search),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: spacing.minTapTarget),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.lg,
                vertical: spacing.sm,
              ),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, color: scheme.onSurfaceVariant),
                  SizedBox(width: spacing.md),
                  Expanded(
                    child: Text(
                      label,
                      style: context.textTheme.bodyLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How the shopping list stands, one tap away. Not there while it is empty.
class _ListCard extends StatelessWidget {
  const _ListCard();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CartCubit>().state;
    if (state.cart.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final spacing = context.spacing;
    final latest = watchLatestProducts(context);
    final list = ShoppingList.of(
      state.cart,
      ticked: state.ticked,
      productOf: (id) => latest[id],
    );
    final progress = list.picked.isEmpty
        ? l10n.productCount(list.lineCount)
        : list.isComplete
        ? l10n.cartAllPicked
        : l10n.cartPicked(list.picked.length, list.lineCount);
    return Padding(
      padding: EdgeInsets.fromLTRB(spacing.lg, spacing.lg, spacing.lg, 0),
      child: Card(
        child: ListTile(
          contentPadding: EdgeInsetsDirectional.only(
            start: spacing.lg,
            end: spacing.md,
          ),
          leading: Icon(
            Icons.checklist_rounded,
            color: context.colorScheme.primary,
          ),
          title: Text(l10n.yourListTitle),
          subtitle: Text(
            l10n.yourListSummary(
              progress,
              list.total.format(context.languageCode),
            ),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.go(AppRoutes.cart),
        ),
      ),
    );
  }
}

/// One part of the page could not be loaded; the rest works.
class _PartFailed extends StatelessWidget {
  const _PartFailed({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.lg,
        vertical: spacing.sm,
      ),
      child: Card(
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            spacing.lg,
            spacing.sm,
            spacing.sm,
            spacing.sm,
          ),
          child: Row(
            children: [
              Expanded(child: Text(message)),
              TextButton(onPressed: onRetry, child: Text(context.l10n.retry)),
            ],
          ),
        ),
      ),
    );
  }
}
