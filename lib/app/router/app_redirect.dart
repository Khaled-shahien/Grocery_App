import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/features/app_status/domain/app_status.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';

/// Pure navigation policy, evaluated by go_router on every navigation and
/// whenever the session, settings or app status change.
///
/// Order: blocking app states (force update / maintenance) → session not yet
/// known → onboarding → signed-in users leave auth screens. Nothing needs an
/// account: without one, the cart and the favorites live on the phone. Deep
/// links survive the detour through `?from=`.
String? resolveRedirect({
  required Uri uri,
  required SessionStatus session,
  required bool onboardingSeen,
  AppStatus appStatus = AppStatus.ok,
}) {
  final path = uri.path;
  final from = _safeFrom(uri.queryParameters['from']);

  switch (appStatus) {
    case AppStatus.updateRequired:
      return path == AppRoutes.updateRequired ? null : AppRoutes.updateRequired;
    case AppStatus.maintenance:
      return path == AppRoutes.maintenance ? null : AppRoutes.maintenance;
    case AppStatus.ok:
      break;
  }
  final leavingBlockingScreen =
      path == AppRoutes.updateRequired || path == AppRoutes.maintenance;

  switch (session) {
    case SessionStatus.unknown:
      if (path == AppRoutes.splash) return null;
      return _withFrom(
        AppRoutes.splash,
        leavingBlockingScreen ? from : _target(uri),
      );

    case SessionStatus.unauthenticated:
      if (!onboardingSeen) {
        return path == AppRoutes.onboarding || path == AppRoutes.privacy
            ? null
            : AppRoutes.onboarding;
      }
      if (path == AppRoutes.splash ||
          path == AppRoutes.onboarding ||
          leavingBlockingScreen) {
        return from ?? AppRoutes.home;
      }
      // Greets a new account by name. Right after sign-up the session can be
      // a moment behind; the sign-in page passes on once it arrives.
      if (path == AppRoutes.welcome) {
        return _withFrom(AppRoutes.login, _target(uri));
      }
      return null;

    case SessionStatus.authenticated:
      if (AppRoutes.signedOutOnlyRoutes.contains(path) ||
          leavingBlockingScreen) {
        return from ?? AppRoutes.home;
      }
      return null;
  }
}

String _target(Uri uri) => uri.toString();

String _withFrom(String route, String? from) {
  if (from == null || from == AppRoutes.home || from == '/') return route;
  return Uri(path: route, queryParameters: {'from': from}).toString();
}

/// Only same-app absolute paths are accepted (no `//host` or schemes), so a
/// crafted link cannot redirect elsewhere.
String? _safeFrom(String? from) {
  if (from == null || from.isEmpty) return null;
  if (!from.startsWith('/') || from.startsWith('//')) return null;
  final path = Uri.tryParse(from)?.path;
  if (path == null) return null;
  if (AppRoutes.signedOutOnlyRoutes.contains(path) ||
      path == AppRoutes.signUp) {
    return null;
  }
  return from;
}
