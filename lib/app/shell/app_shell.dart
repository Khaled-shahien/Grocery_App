import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/core/connectivity/connectivity_cubit.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/presentation/load_state.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:grocery_app/features/catalog/presentation/cubit/catalog_cubits.dart';
import 'package:grocery_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:grocery_app/features/settings/settings_cubit.dart';

/// Tab scaffold for the signed-in app: Material 3 navigation (bar on
/// phones, rail on wide screens), offline banner and the one-time
/// analytics consent prompt.
class AppShell extends StatefulWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAskConsent());
  }

  Future<void> _maybeAskConsent() async {
    final settings = context.read<SettingsCubit>();
    if (!mounted || settings.state.analyticsConsent != null) return;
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

  /// Retries loads that failed while offline.
  void _onConnectivityChanged(BuildContext context, ConnectivityStatus status) {
    if (status != ConnectivityStatus.online) return;
    final catalog = context.read<CatalogCubit>();
    final home = context.read<HomeCubit>();
    if (catalog.state.status == LoadStatus.failure) unawaited(catalog.retry());
    if (home.state.status == LoadStatus.failure) unawaited(home.retry());
  }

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

    Widget badged(IconData icon, int count) =>
        Badge.count(count: count, isLabelVisible: count > 0, child: Icon(icon));

    final body = Column(
      children: [
        const _OfflineBanner(),
        Expanded(child: widget.navigationShell),
      ],
    );

    return BlocListener<ConnectivityCubit, ConnectivityStatus>(
      listener: _onConnectivityChanged,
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
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final offline = context.select<ConnectivityCubit, bool>(
      (cubit) => cubit.state == ConnectivityStatus.offline,
    );
    final colors = context.colors;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      child: offline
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
                            context.l10n.offlineBanner,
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
