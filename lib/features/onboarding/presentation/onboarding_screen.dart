import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/features/settings/settings_cubit.dart';

/// First-launch introduction: what the app does, and that it needs no
/// account. Skippable from any page; every exit marks it as seen.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _images = [
    'assets/images/girl_with_grocery_bag.png',
    'assets/images/vegetable_basket.webp',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Opens the app, with the sign-in page on top for [signIn], so that Back
  /// leads into the app from there.
  Future<void> _finish({bool signIn = false}) async {
    // This page can be gone once the introduction counts as seen.
    final router = GoRouter.of(context);
    await context.read<SettingsCubit>().completeOnboarding();
    router.go(AppRoutes.home);
    if (signIn) unawaited(router.push(AppRoutes.login));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final pages = [
      (l10n.onboarding1Title, l10n.onboarding1Body),
      (l10n.onboarding2Title, l10n.onboarding2Body),
    ];
    final isLast = _page == pages.length - 1;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _finish,
                child: Text(l10n.onboardingSkip),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (page) => setState(() => _page = page),
                itemBuilder: (context, index) {
                  final (title, body) = pages[index];
                  return Semantics(
                    label: l10n.onboardingPageLabel(index + 1, pages.length),
                    child: _OnboardingPage(
                      image: _images[index],
                      title: title,
                      body: body,
                    ),
                  );
                },
              ),
            ),
            _PageDots(count: pages.length, current: _page),
            Padding(
              padding: EdgeInsets.all(spacing.xl),
              child: Container(
                width: double.infinity,
                constraints: BoxConstraints(maxWidth: spacing.maxContentWidth),
                child: isLast
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton(
                            onPressed: _finish,
                            child: Text(l10n.startShopping),
                          ),
                          SizedBox(height: spacing.sm),
                          TextButton(
                            onPressed: () => _finish(signIn: true),
                            child: Text(l10n.onboardingHaveAccount),
                          ),
                        ],
                      )
                    : FilledButton(
                        onPressed: () => unawaited(
                          reduceMotion
                              ? Future.sync(
                                  () => _controller.jumpToPage(_page + 1),
                                )
                              : _controller.nextPage(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeOutCubic,
                                ),
                        ),
                        child: Text(l10n.onboardingNext),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.image,
    required this.title,
    required this.body,
  });

  final String image;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return LayoutBuilder(
      builder: (context, constraints) {
        final imageHeight = (constraints.maxHeight * 0.55).clamp(0.0, 360.0);
        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: spacing.xl),
          child: Column(
            children: [
              if (imageHeight > 80)
                ExcludeSemantics(
                  child: Image.asset(
                    image,
                    height: imageHeight,
                    cacheHeight:
                        (imageHeight * MediaQuery.devicePixelRatioOf(context))
                            .round(),
                  ),
                ),
              SizedBox(height: spacing.xl),
              Text(
                title,
                textAlign: TextAlign.center,
                style: context.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: spacing.md),
              Text(
                body,
                textAlign: TextAlign.center,
                style: context.textTheme.titleMedium?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == current ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == current ? scheme.primary : scheme.outlineVariant,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}
