import 'package:flutter/material.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';

/// Built-in privacy policy, used when `PRIVACY_POLICY_URL` is not set.
/// Store listings still need a public URL (docs/HUMAN_ACTIONS.md).
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyPolicy)),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: spacing.maxContentWidth),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(spacing.xl),
            child: SelectableText(
              l10n.privacyPolicyBody,
              style: context.textTheme.bodyLarge?.copyWith(height: 1.5),
            ),
          ),
        ),
      ),
    );
  }
}
