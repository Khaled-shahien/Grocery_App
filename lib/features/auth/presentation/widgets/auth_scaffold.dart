import 'package:flutter/material.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';

/// Shared layout for auth screens: decorative header image and a
/// width-constrained, scrollable form card that survives the keyboard,
/// landscape and 200% text.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.title,
    required this.child,
    this.subtitle,
    this.showBackButton = false,
    super.key,
  });

  static const headerImage = 'assets/images/healthy_food_bowl_1.png';

  final String title;
  final String? subtitle;
  final Widget child;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final size = MediaQuery.sizeOf(context);
    // Hide the image when vertical space is scarce (landscape, keyboard).
    final showHeader = size.height > 640;

    return Scaffold(
      appBar: showBackButton
          ? AppBar(backgroundColor: Colors.transparent)
          : null,
      extendBodyBehindAppBar: true,
      body: CustomScrollView(
        slivers: [
          if (showHeader)
            SliverToBoxAdapter(
              child: ExcludeSemantics(
                child: Image.asset(
                  headerImage,
                  height: size.height * 0.28,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  cacheWidth:
                      (size.width * MediaQuery.devicePixelRatioOf(context))
                          .round(),
                ),
              ),
            ),
          SliverSafeArea(
            top: !showHeader,
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: spacing.maxContentWidth,
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      spacing.xl,
                      showHeader ? spacing.xl : spacing.xxl * 2,
                      spacing.xl,
                      spacing.xl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: context.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (subtitle != null) ...[
                          SizedBox(height: spacing.xs),
                          Text(
                            subtitle!,
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: context.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        SizedBox(height: spacing.xl),
                        child,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Don't have an account? [Create account]" row that wraps at large text.
class AuthSwitchPrompt extends StatelessWidget {
  const AuthSwitchPrompt({
    required this.prompt,
    required this.action,
    required this.onPressed,
    super.key,
  });

  final String prompt;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(prompt, style: context.textTheme.bodyMedium),
        TextButton(onPressed: onPressed, child: Text(action)),
      ],
    );
  }
}

void showFailureSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
