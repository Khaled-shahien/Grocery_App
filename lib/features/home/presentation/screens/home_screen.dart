import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/presentation/load_state.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/core/widgets/app_network_image.dart';
import 'package:grocery_app/core/widgets/section_header.dart';
import 'package:grocery_app/core/widgets/state_views.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';
import 'package:grocery_app/features/catalog/presentation/cubit/catalog_cubits.dart';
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
  static const _dealsPreviewCount = 4;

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
    final spacing = context.spacing;
    final name = context.select<SessionCubit, String>(
      (cubit) => cubit.state.displayName,
    );
    final home = context.watch<HomeCubit>().state;
    final catalog = context.watch<CatalogCubit>().state;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    spacing.lg,
                    spacing.lg,
                    spacing.lg,
                    spacing.sm,
                  ),
                  child: Semantics(
                    header: true,
                    child: Text(
                      name.isEmpty
                          ? _greeting(l10n)
                          : l10n.greetingWithName(_greeting(l10n), name),
                      style: context.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: spacing.lg),
                  child: _SearchEntry(label: l10n.searchHint),
                ),
              ),
              if (home.data == null && home.status == LoadStatus.failure)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorView(
                    failure: home.failure!,
                    onRetry: context.read<HomeCubit>().retry,
                  ),
                )
              else ...[
                SliverToBoxAdapter(
                  child: SectionHeader(title: l10n.recommendedTitle),
                ),
                SliverToBoxAdapter(
                  child: _RecommendedCarousel(items: home.data?.recommended),
                ),
                SliverToBoxAdapter(
                  child: SectionHeader(
                    title: l10n.categoriesTitle,
                    onSeeAll: () => context.go(AppRoutes.categories),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _CategoryStrip(categories: catalog.data?.categories),
                ),
                SliverToBoxAdapter(
                  child: SectionHeader(
                    title: l10n.trendingDealsTitle,
                    onSeeAll: () => context.push(AppRoutes.deals),
                  ),
                ),
                if (home.data case final feed?)
                  SliverProductGrid(
                    products: feed.deals.take(_dealsPreviewCount).toList(),
                  )
                else
                  const SliverToBoxAdapter(
                    child: SizedBox(
                      height: 560,
                      child: ProductGridSkeleton(itemCount: 4),
                    ),
                  ),
              ],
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
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(spacing.radiusXl),
        child: InkWell(
          borderRadius: BorderRadius.circular(spacing.radiusXl),
          onTap: () => context.push(AppRoutes.search),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: spacing.minTapTarget),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: spacing.lg),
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

class _RecommendedCarousel extends StatelessWidget {
  const _RecommendedCarousel({required this.items});

  /// Null while loading.
  final List<RecommendedItem>? items;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final height =
        140 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    final items = this.items;
    if (items != null && items.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: spacing.lg),
        itemCount: items?.length ?? 3,
        separatorBuilder: (_, _) => SizedBox(width: spacing.md),
        itemBuilder: (context, index) {
          if (items == null) {
            return SkeletonBox(width: 220, radius: spacing.radiusLg);
          }
          return _RecommendedCard(item: items[index]);
        },
      ),
    );
  }
}

class _RecommendedCard extends StatelessWidget {
  const _RecommendedCard({required this.item});

  final RecommendedItem item;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return SizedBox(
      width: 220,
      child: Card(
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppNetworkImage(url: item.imageUrl),
            // Scrim keeps the white text readable on any photo (AA).
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xCC000000)],
                  stops: [0.35, 1],
                ),
              ),
            ),
            PositionedDirectional(
              start: spacing.md,
              end: spacing.md,
              bottom: spacing.md,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (item.description != null)
                    Text(
                      item.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.categories});

  final List<Category>? categories;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final categories = this.categories;
    return SizedBox(
      height: 56 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: spacing.lg),
        itemCount: categories?.length ?? 5,
        separatorBuilder: (_, _) => SizedBox(width: spacing.sm),
        itemBuilder: (context, index) => categories == null
            ? SkeletonBox(width: 110, radius: spacing.radiusSm)
            : Center(child: CategoryChip(category: categories[index])),
      ),
    );
  }
}
