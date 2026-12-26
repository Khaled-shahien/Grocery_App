import 'dart:ui';

import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/core/observability/crash_reporter.dart';
import 'package:grocery_app/core/sharing/text_sharer.dart';

/// Records everything reported, for assertions.
class RecordingCrashReporter implements CrashReporter {
  final errors = <Object>[];
  bool? collectionEnabled;

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    bool fatal = false,
    String? reason,
  }) async => errors.add(error);

  @override
  Future<void> setCollectionEnabled({required bool enabled}) async =>
      collectionEnabled = enabled;
}

/// Remembers what would have been shared.
class RecordingTextSharer implements TextSharer {
  final texts = <String>[];

  @override
  Future<void> share(String text, {Rect? origin}) async => texts.add(text);
}

/// Records analytics events by name.
class RecordingAnalytics extends NoopAnalyticsService {
  final events = <String>[];
  bool? collectionEnabled;

  @override
  Future<void> logLogin() async => events.add('login');

  @override
  Future<void> logSignUp() async => events.add('sign_up');

  @override
  Future<void> logSearch(String term) async => events.add('search:$term');

  @override
  Future<void> logAddToCart({
    required String productId,
    required int quantity,
    required int unitPriceMinor,
  }) async => events.add('add_to_cart:$productId');

  @override
  Future<void> logRemoveFromCart({required String productId}) async =>
      events.add('remove_from_cart:$productId');

  @override
  Future<void> logAddToWishlist({required String productId}) async =>
      events.add('add_to_wishlist:$productId');

  @override
  Future<void> setCollectionEnabled({required bool enabled}) async =>
      collectionEnabled = enabled;
}
