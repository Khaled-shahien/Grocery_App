import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/core/connectivity/connectivity_cubit.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/presentation/load_state.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/core/widgets/snack_bars.dart';
import 'package:grocery_app/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';
import 'package:grocery_app/features/catalog/presentation/cubit/catalog_cubits.dart';
import 'package:grocery_app/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:grocery_app/features/home/domain/entities/home_feed.dart';
import 'package:grocery_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:grocery_app/features/settings/settings_cubit.dart';

/// Tab scaffold: Material 3 navigation (bar on phones, rail on wide
/// screens), the offline banner, notices that matter on every tab and the
/// one-time analytics consent prompt.
class AppShell extends StatefulWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final AppLifecycleListener _lifecycle;
  bool _refreshNoticeShown = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAskConsent());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _maybeAskConsent() async {
    if (!mounted) return;
    final settings = context.read<SettingsCubit>();
    if (settings.state.analyticsConsent != null) return;
    // Not on top of a page that was opened at the same time, such as the
    // sign-in page after the introduction. The next start asks again.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final l10n = context.l10n;
    final granted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.insights_outlined),
        title: Text(l10n.consentTitle),
        content: Text(l10n.consentBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.consentDeny),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.consentAllow),
          ),
        ],
      ),
    );
    await settings.setAnalyticsConsent(granted: granted ?? false);
  }

  void _onTabSelected(int index) {
    widget.navigationShell.goBranch(
      index,
      // Re-tapping the current tab pops it to its root.
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  /// Somebody can come back after hours: prices should be today's.
  void _onResume() {
    if (!mounted) return;
    unawaited(context.read<CatalogCubit>().revalidate());
    unawaited(context.read<HomeCubit>().revalidate());
    _moveGuestLists();
  }

  /// What was collected before signing in and could not be added yet.
  void _moveGuestLists() {
    unawaited(context.read<CartCubit>().moveGuestCart());
    unawaited(context.read<FavoritesCubit>().moveGuestFavorites());
  }

  /// Catches up on everything that failed while offline.
  void _onConnectivityChanged(BuildContext context, ConnectivityStatus status) {
    if (status != ConnectivityStatus.online) return;
    final catalog = context.read<CatalogCubit>();
    final home = context.read<HomeCubit>();
    if (catalog.state.failure != null) unawaited(catalog.retry());
    if (home.state.failure != null) unawaited(home.retry());
    _moveGuestLists();
  }

  /// The older products stay on screen, so without a word they would pass
  /// for today's.
  void _onRefreshFailed(BuildContext context, LoadState<Object?> state) {
    final offline =
        context.read<ConnectivityCubit>().state == ConnectivityStatus.offline;
    // Offline the banner says it already. Both lists usually fail together.
    if (offline || _refreshNoticeShown) return;
    _refreshNoticeShown = true;
    unawaited(
      showSnackBar(
        context,
        context.l10n.refreshFailed,
      ).closed.whenComplete(() => _refreshNoticeShown = false),
    );
  }

  static bool _refreshFailed(
    LoadState<Object?> previous,
    LoadState<Object?> current,
  ) => current.failure != null && previous.failure == null && current.hasData;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cartCount = context.select<CartCubit, int>(
      (cubit) => cubit.state.cart.unitCount,
    );
    final destinations = [
      (Icons.home_outlined, Icons.home_rounded, l10n.navHome, 0),
      (
        Icons.grid_view_outlined,
        Icons.grid_view_rounded,
        l10n.navCategories,
        0,
      ),
      (Icons.favorite_border, Icons.favorite_rounded, l10n.navFavorites, 0),
      (
        Icons.shopping_bag_outlined,
        Icons.shopping_bag_rounded,
        l10n.navCart,
        cartCount,
      ),
      (Icons.person_outline_rounded, Icons.person_rounded, l10n.navProfile, 0),
    ];

    // The number grows with large text only so far: beyond that it would hide
    // the icon it belongs to.
    Widget badged(IconData icon, int count) =>
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Badge.count(
            count: count,
            isLabelVisible: count > 0,
            child: Icon(icon),
          ),
        );

    final offline = context.select<ConnectivityCubit, bool>(
      (cubit) => cubit.state == ConnectivityStatus.offline,
    );
    final body = Column(
      children: [
        _OfflineBanner(visible: offline),
        Expanded(
          // The banner sits under the status bar, so the page must not leave
          // room for it a second time. The builder gives the padding inside
          // the scaffold: the one out here still counts the bar at the bottom.
          child: Builder(
            builder: (context) => MediaQuery.removePadding(
              context: context,
              removeTop: offline,
              child: widget.navigationShell,
            ),
          ),
        ),
      ],
    );

    return MultiBlocListener(
      listeners: [
        BlocListener<ConnectivityCubit, ConnectivityStatus>(
          listener: _onConnectivityChanged,
        ),
        BlocListener<CatalogCubit, LoadState<Catalog>>(
          listenWhen: _refreshFailed,
          listener: _onRefreshFailed,
        ),
        BlocListener<HomeCubit, LoadState<HomeFeed>>(
          listenWhen: _refreshFailed,
          listener: _onRefreshFailed,
        ),
        BlocListener<CartCubit, CartState>(
          listenWhen: (previous, current) =>
              current.syncFailureCount > previous.syncFailureCount,
          listener: (context, _) => showSnackBar(context, l10n.cartSyncError),
        ),
        BlocListener<CartCubit, CartState>(
          listenWhen: (previous, current) =>
              current.movedToAccountCount > previous.movedToAccountCount,
          listener: (context, _) =>
              showSnackBar(context, l10n.cartMovedToAccount),
        ),
        BlocListener<FavoritesCubit, FavoritesState>(
          listenWhen: (previous, current) =>
              current.syncFailureCount > previous.syncFailureCount,
          listener: (context, _) =>
              showSnackBar(context, l10n.favoritesSyncError),
        ),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 840) {
            return Scaffold(
              body: Row(
                children: [
                  NavigationRail(
                    selectedIndex: widget.navigationShell.currentIndex,
                    onDestinationSelected: _onTabSelected,
                    labelType: NavigationRailLabelType.all,
                    destinations: [
                      for (final (icon, selected, label, count) in destinations)
                        NavigationRailDestination(
                          icon: badged(icon, count),
                          selectedIcon: badged(selected, count),
                          label: Text(label),
                        ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: body),
                ],
              ),
            );
          }
          return Scaffold(
            body: body,
            bottomNavigationBar: NavigationBar(
              selectedIndex: widget.navigationShell.currentIndex,
              onDestinationSelected: _onTabSelected,
              destinations: [
                for (final (icon, selected, label, count) in destinations)
                  NavigationDestination(
                    icon: badged(icon, count),
                    selectedIcon: badged(selected, count),
                    label: label,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    final hasProducts = context.select<CatalogCubit, bool>(
      (cubit) => cubit.state.hasData,
    );
    final colors = context.colors;
    return AnimatedSize(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      child: visible
          ? Semantics(
              liveRegion: true,
              child: Material(
                color: colors.warningContainer,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.spacing.lg,
                      vertical: context.spacing.sm,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.wifi_off_rounded,
                          color: colors.onWarningContainer,
                        ),
                        SizedBox(width: context.spacing.md),
                        Expanded(
                          child: Text(
                            hasProducts
                                ? context.l10n.offlineBannerSaved
                                : context.l10n.offlineBanner,
                            style: TextStyle(color: colors.onWarningContainer),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : const SizedBox(width: double.infinity),
    );
  }
}
