import 'package:flutter/material.dart';
import 'package:grocery_app/core/l10n/l10n.dart';

/// Shown only while the session is being restored (usually a few frames).
/// The router leaves it as soon as auth state is known; there is no fixed
/// delay any more (audit P-02).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Semantics(
          label: context.l10n.appTitle,
          child: Image.asset(
            'assets/images/lemon_icon.png',
            width: 120,
            height: 120,
            cacheWidth: 360,
          ),
        ),
      ),
    );
  }
}
