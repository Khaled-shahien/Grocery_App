import 'package:dio/dio.dart';

/// Adds `Authorization: Bearer <Firebase ID token>` to requests.
///
/// Attach it **only** to clients for first-party backends that verify
/// Firebase ID tokens. It is deliberately not attached to the demo
/// mockapi.io clients: sending user tokens to a third party would leak
/// credentials (see `DioClientFactory`).
class AuthTokenInterceptor extends Interceptor {
  AuthTokenInterceptor(this._tokenProvider);

  /// Returns the current ID token, or null when signed out.
  final Future<String?> Function() _tokenProvider;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final token = await _tokenProvider();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      handler.next(options);
    } on Object catch (error) {
      handler.reject(
        DioException(requestOptions: options, error: error),
        true,
      );
    }
  }
}
