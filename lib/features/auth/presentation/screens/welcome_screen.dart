import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';

/// Shown once after sign-up. The user is already signed in, so the
/// action leads into the app (previously it bounced to the login screen,
/// audit H-02).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const _image = 'assets/images/party_balloons.png';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final session = context.watch<SessionCubit>().state;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(spacing.xl),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: spacing.maxContentWidth),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ExcludeSemantics(
                    child: Image.asset(_image, height: 160, cacheHeight: 480),
                  ),
                  SizedBox(height: spacing.xl),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.welcomeTitle(session.displayName),
                      textAlign: TextAlign.center,
                      style: context.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(height: spacing.md),
                  Text(
                    l10n.welcomeBody(session.user?.email ?? ''),
                    textAlign: TextAlign.center,
                    style: context.textTheme.bodyLarge?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: spacing.xxl),
                  FilledButton(
                    onPressed: () => context.go(AppRoutes.home),
                    child: Text(l10n.startShopping),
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
