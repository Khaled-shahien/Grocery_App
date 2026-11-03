import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:grocery_app/core/money/money.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/core/observability/crash_reporter.dart';

/// Crashlytics-backed [CrashReporter]. Collection is disabled until the
/// user consents (manifest/Info.plist default + [setCollectionEnabled]).
class FirebaseCrashReporter implements CrashReporter {
  FirebaseCrashReporter(this._crashlytics);

  final FirebaseCrashlytics _crashlytics;

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    bool fatal = false,
    String? reason,
  }) {
    return _crashlytics.recordError(
      error,
      stackTrace,
      fatal: fatal,
      reason: reason,
    );
  }

  /// The pseudonymous Firebase uid, never the email.
  @override
  Future<void> setUserId(String? userId) =>
      _crashlytics.setUserIdentifier(userId ?? '');

  /// Never collects from debug builds.
  @override
  Future<void> setCollectionEnabled({required bool enabled}) =>
      _crashlytics.setCrashlyticsCollectionEnabled(enabled && !kDebugMode);
}

/// Firebase Analytics using GA4 recommended e-commerce events.
class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService(this._analytics);

  final FirebaseAnalytics _analytics;

  static const _method = 'password';
  static const _currency = Money.currencyCode;

  @override
  Future<void> logSignUp() => _analytics.logSignUp(signUpMethod: _method);

  @override
  Future<void> logLogin() => _analytics.logLogin(loginMethod: _method);

  @override
  Future<void> logSearch(String term) => _analytics.logSearch(searchTerm: term);

  @override
  Future<void> logViewItem({required String productId}) =>
      _analytics.logViewItem(items: [AnalyticsEventItem(itemId: productId)]);

  @override
  Future<void> logAddToCart({
    required String productId,
    required int quantity,
    required int unitPriceMinor,
  }) {
    final price = unitPriceMinor / 100;
    return _analytics.logAddToCart(
      currency: _currency,
      value: price * quantity,
      items: [
        AnalyticsEventItem(itemId: productId, quantity: quantity, price: price),
      ],
    );
  }

  @override
  Future<void> logRemoveFromCart({required String productId}) => _analytics
      .logRemoveFromCart(items: [AnalyticsEventItem(itemId: productId)]);

  @override
  Future<void> logAddToWishlist({required String productId}) => _analytics
      .logAddToWishlist(items: [AnalyticsEventItem(itemId: productId)]);

  @override
  Future<void> logBeginCheckout({
    required int itemCount,
    required int subtotalMinor,
  }) => _analytics.logBeginCheckout(
    currency: _currency,
    value: subtotalMinor / 100,
    parameters: {'item_count': itemCount},
  );

  @override
  Future<void> setUserId(String? userId) => _analytics.setUserId(id: userId);

  @override
  Future<void> setCollectionEnabled({required bool enabled}) =>
      _analytics.setAnalyticsCollectionEnabled(enabled);
}
