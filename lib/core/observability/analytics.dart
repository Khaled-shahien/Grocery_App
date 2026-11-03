/// Product analytics, decoupled from any SDK.
///
/// Events carry ids and amounts only, never names, emails or other PII.
/// The Firebase implementation only sends when the user has consented.
abstract interface class AnalyticsService {
  Future<void> logSignUp();

  Future<void> logLogin();

  Future<void> logSearch(String term);

  Future<void> logViewItem({required String productId});

  Future<void> logAddToCart({
    required String productId,
    required int quantity,
    required int unitPriceMinor,
  });

  Future<void> logRemoveFromCart({required String productId});

  Future<void> logAddToWishlist({required String productId});

  Future<void> logBeginCheckout({
    required int itemCount,
    required int subtotalMinor,
  });

  Future<void> setUserId(String? userId);

  Future<void> setCollectionEnabled({required bool enabled});
}

/// No-op implementation for tests and unsupported environments.
class NoopAnalyticsService implements AnalyticsService {
  const NoopAnalyticsService();

  @override
  Future<void> logSignUp() async {}

  @override
  Future<void> logLogin() async {}

  @override
  Future<void> logSearch(String term) async {}

  @override
  Future<void> logViewItem({required String productId}) async {}

  @override
  Future<void> logAddToCart({
    required String productId,
    required int quantity,
    required int unitPriceMinor,
  }) async {}

  @override
  Future<void> logRemoveFromCart({required String productId}) async {}

  @override
  Future<void> logAddToWishlist({required String productId}) async {}

  @override
  Future<void> logBeginCheckout({
    required int itemCount,
    required int subtotalMinor,
  }) async {}

  @override
  Future<void> setUserId(String? userId) async {}

  @override
  Future<void> setCollectionEnabled({required bool enabled}) async {}
}
