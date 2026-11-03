import 'dart:math';

import 'package:dio/dio.dart';

/// Retries idempotent requests (GET/HEAD/OPTIONS) on transient failures
/// with exponential backoff and jitter.
///
/// Non-idempotent requests are never retried: replaying a POST could create
/// duplicates (orders, payments) on a real backend.
class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required Dio dio,
    this.maxRetries = 2,
    this.baseDelay = const Duration(milliseconds: 400),
    Future<void> Function(Duration delay)? sleep,
    Random? random,
  }) : _dio = dio,
       _sleep = sleep ?? Future<void>.delayed,
       _random = random ?? Random();

  final Dio _dio;
  final int maxRetries;
  final Duration baseDelay;
  final Future<void> Function(Duration delay) _sleep;
  final Random _random;

  static const _attemptKey = 'retry_attempt';
  static const _idempotentMethods = {'GET', 'HEAD', 'OPTIONS'};
  static const _retryableStatusCodes = {408, 429, 500, 502, 503, 504};

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final attempt = (options.extra[_attemptKey] as int?) ?? 0;

    if (attempt >= maxRetries || !shouldRetry(err)) {
      handler.next(err);
      return;
    }

    await _sleep(delayFor(attempt));
    options.extra[_attemptKey] = attempt + 1;
    try {
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  bool shouldRetry(DioException err) {
    if (!_idempotentMethods.contains(err.requestOptions.method.toUpperCase())) {
      return false;
    }
    if (err.requestOptions.cancelToken?.isCancelled ?? false) return false;
    return switch (err.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError => true,
      DioExceptionType.badResponse => _retryableStatusCodes.contains(
        err.response?.statusCode,
      ),
      _ => false,
    };
  }

  /// `base * 2^attempt`, plus up to 25% random jitter.
  Duration delayFor(int attempt) {
    final exponential = baseDelay.inMilliseconds * pow(2, attempt);
    final jitter = exponential * 0.25 * _random.nextDouble();
    return Duration(milliseconds: (exponential + jitter).round());
  }
}
