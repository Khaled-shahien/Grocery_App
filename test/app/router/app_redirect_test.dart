import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/app/router/app_redirect.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/features/app_status/domain/app_status.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';

void main() {
  String? redirect(
    String location, {
    SessionStatus session = SessionStatus.authenticated,
    bool onboardingSeen = true,
    AppStatus appStatus = AppStatus.ok,
  }) => resolveRedirect(
    uri: Uri.parse(location),
    session: session,
    onboardingSeen: onboardingSeen,
    appStatus: appStatus,
  );

  group('while the session is unknown', () {
    test('everything goes to the splash, keeping the deep link', () {
      expect(
        redirect(AppRoutes.splash, session: SessionStatus.unknown),
        isNull,
      );
      expect(
        redirect('/product/p1', session: SessionStatus.unknown),
        '/splash?from=%2Fproduct%2Fp1',
      );
      expect(
        redirect(AppRoutes.home, session: SessionStatus.unknown),
        AppRoutes.splash,
      );
    });
  });

  group('signed out', () {
    const out = SessionStatus.unauthenticated;

    test('first launch shows onboarding (privacy policy stays reachable)', () {
      expect(
        redirect(AppRoutes.login, session: out, onboardingSeen: false),
        AppRoutes.onboarding,
      );
      expect(
        redirect(AppRoutes.onboarding, session: out, onboardingSeen: false),
        isNull,
      );
      expect(
        redirect(AppRoutes.privacy, session: out, onboardingSeen: false),
        isNull,
      );
    });

    test('auth screens are reachable', () {
      for (final route in [
        AppRoutes.login,
        AppRoutes.signUp,
        AppRoutes.forgotPassword,
        AppRoutes.privacy,
      ]) {
        expect(redirect(route, session: out), isNull, reason: route);
      }
    });

    test('the whole app is open without an account', () {
      for (final route in [
        AppRoutes.home,
        AppRoutes.categories,
        AppRoutes.favorites,
        AppRoutes.cart,
        AppRoutes.profile,
        AppRoutes.search,
        '/product/p1',
      ]) {
        expect(redirect(route, session: out), isNull, reason: route);
      }
    });

    test('splash and onboarding lead into the app or to the deep link', () {
      expect(redirect(AppRoutes.splash, session: out), AppRoutes.home);
      expect(redirect(AppRoutes.onboarding, session: out), AppRoutes.home);
      expect(
        redirect('/splash?from=%2Fproduct%2Fp1', session: out),
        '/product/p1',
      );
    });

    test('the greeting after sign-up waits for the session', () {
      final waiting = redirect(AppRoutes.welcome, session: out);
      expect(waiting, '/login?from=%2Fwelcome');
      expect(redirect(waiting!), AppRoutes.welcome);
    });
  });

  group('signed in', () {
    test('leaves signed-out-only screens for home or the pending target', () {
      expect(redirect(AppRoutes.login), AppRoutes.home);
      expect(redirect(AppRoutes.splash), AppRoutes.home);
      expect(redirect(AppRoutes.onboarding), AppRoutes.home);
      expect(redirect('/login?from=%2Fcart'), AppRoutes.cart);
    });

    test('app screens and the sign-up flow are left alone', () {
      // Sign-up stays so the screen can navigate to /welcome itself.
      for (final route in [
        AppRoutes.home,
        AppRoutes.cart,
        AppRoutes.signUp,
        AppRoutes.welcome,
        '/product/p1',
      ]) {
        expect(redirect(route), isNull, reason: route);
      }
    });

    test('rejects open redirects and loops in ?from=', () {
      expect(redirect('/login?from=https%3A%2F%2Fevil.com'), AppRoutes.home);
      expect(redirect('/login?from=%2F%2Fevil.com'), AppRoutes.home);
      expect(redirect('/login?from=%2Flogin'), AppRoutes.home);
    });
  });

  group('blocking app states', () {
    test('force update wins over everything', () {
      for (final session in SessionStatus.values) {
        expect(
          redirect(
            AppRoutes.cart,
            session: session,
            appStatus: AppStatus.updateRequired,
          ),
          AppRoutes.updateRequired,
        );
      }
      expect(
        redirect(AppRoutes.updateRequired, appStatus: AppStatus.updateRequired),
        isNull,
      );
    });

    test('maintenance blocks the app', () {
      expect(
        redirect(AppRoutes.home, appStatus: AppStatus.maintenance),
        AppRoutes.maintenance,
      );
    });

    test('users leave the blocking screen when it is lifted', () {
      expect(redirect(AppRoutes.maintenance), AppRoutes.home);
      expect(
        redirect(AppRoutes.maintenance, session: SessionStatus.unauthenticated),
        AppRoutes.home,
      );
    });
  });
}
