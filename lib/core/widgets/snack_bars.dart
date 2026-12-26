import 'package:flutter/material.dart';
import 'package:grocery_app/core/l10n/l10n.dart';

/// Shows [message] in place of any notice that is still on screen.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showSnackBar(
  BuildContext context,
  String message,
) {
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  return messenger.showSnackBar(SnackBar(content: Text(message)));
}

/// Like [showSnackBar], with an "Undo" that calls [undo].
void showUndoSnackBar(BuildContext context, String message, VoidCallback undo) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        // Stays until dismissed only for screen-reader users (D-25).
        persist: MediaQuery.accessibleNavigationOf(context),
        action: SnackBarAction(label: context.l10n.undo, onPressed: undo),
      ),
    );
}
