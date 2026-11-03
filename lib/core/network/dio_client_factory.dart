import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:grocery_app/core/network/auth_token_interceptor.dart';
import 'package:grocery_app/core/network/retry_interceptor.dart';

/// Builds hardened [Dio] clients: HTTPS base URL, bounded timeouts,
/// retry for idempotent requests and debug-only logging.
abstract final class DioClientFactory {
  static const connectTimeout = Duration(seconds: 10);
  static const receiveTimeout = Duration(seconds: 15);
  static const sendTimeout = Duration(seconds: 15);

  static Dio create({
    required String baseUrl,
    AuthTokenInterceptor? authInterceptor,
    bool enableLogging = kDebugMode,
  }) {
    assert(baseUrl.startsWith('https://'), 'Only HTTPS endpoints are allowed');

    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: connectTimeout,
        receiveTimeout: receiveTimeout,
        sendTimeout: sendTimeout,
        responseType: ResponseType.json,
        headers: const {'Accept': 'application/json'},
      ),
    );

    dio.interceptors.addAll([
      ?authInterceptor,
      RetryInterceptor(dio: dio),
      if (enableLogging)
        // Bodies may contain PII; headers may contain tokens. Log only the
        // request line and status in debug builds.
        LogInterceptor(
          requestHeader: false,
          responseHeader: false,
          request: true,
          requestBody: false,
          responseBody: false,
          logPrint: (line) => debugPrint(line.toString()),
        ),
    ]);
    return dio;
  }
}
