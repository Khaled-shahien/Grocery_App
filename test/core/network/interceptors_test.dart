import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/network/auth_token_interceptor.dart';
import 'package:grocery_app/core/network/dio_client_factory.dart';
import 'package:grocery_app/core/network/retry_interceptor.dart';

/// Adapter that replays scripted responses and records every request.
class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this._script);

  final List<Object> _script; // int status codes or DioExceptionType
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final step = _script[requests.length - 1];
    if (step is DioExceptionType) {
      throw DioException(requestOptions: options, type: step);
    }
    return ResponseBody.fromString(
      '{}',
      step as int,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  Dio dioWith(_ScriptedAdapter adapter, {List<Duration>? delays}) {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/'))
      ..httpClientAdapter = adapter;
    dio.interceptors.add(
      RetryInterceptor(dio: dio, sleep: (d) async => delays?.add(d)),
    );
    return dio;
  }

  group('RetryInterceptor', () {
    test(
      'retries idempotent GETs on transient errors, then succeeds',
      () async {
        final adapter = _ScriptedAdapter([
          DioExceptionType.connectionTimeout,
          503,
          200,
        ]);
        final delays = <Duration>[];
        final response = await dioWith(
          adapter,
          delays: delays,
        ).get<Object?>('x');
        expect(response.statusCode, 200);
        expect(adapter.requests, hasLength(3));
        expect(delays, hasLength(2));
        expect(delays[1], greaterThan(delays[0])); // exponential backoff
      },
    );

    test('gives up after maxRetries', () async {
      final adapter = _ScriptedAdapter([503, 503, 503, 200]);
      await expectLater(
        dioWith(adapter).get<Object?>('x'),
        throwsA(isA<DioException>()),
      );
      expect(adapter.requests, hasLength(3)); // 1 + 2 retries
    });

    test('never retries non-idempotent requests', () async {
      final adapter = _ScriptedAdapter([503, 200]);
      await expectLater(
        dioWith(adapter).post<Object?>('x'),
        throwsA(isA<DioException>()),
      );
      expect(adapter.requests, hasLength(1));
    });

    test('does not retry client errors', () async {
      final adapter = _ScriptedAdapter([404, 200]);
      await expectLater(
        dioWith(adapter).get<Object?>('x'),
        throwsA(isA<DioException>()),
      );
      expect(adapter.requests, hasLength(1));
    });

    test('delay grows exponentially with bounded jitter', () {
      final interceptor = RetryInterceptor(dio: Dio());
      for (var attempt = 0; attempt < 3; attempt++) {
        final base = 400 * (1 << attempt);
        final delay = interceptor.delayFor(attempt).inMilliseconds;
        expect(delay, inInclusiveRange(base, (base * 1.25).ceil()));
      }
    });
  });

  group('AuthTokenInterceptor', () {
    test('adds a bearer token when available', () async {
      final adapter = _ScriptedAdapter([200]);
      final dio = Dio()
        ..httpClientAdapter = adapter
        ..interceptors.add(AuthTokenInterceptor(() async => 'abc'));
      await dio.get<Object?>('https://api.example.com/x');
      expect(adapter.requests.single.headers['Authorization'], 'Bearer abc');
    });

    test('sends no header when signed out', () async {
      final adapter = _ScriptedAdapter([200]);
      final dio = Dio()
        ..httpClientAdapter = adapter
        ..interceptors.add(AuthTokenInterceptor(() async => null));
      await dio.get<Object?>('https://api.example.com/x');
      expect(adapter.requests.single.headers, isNot(contains('Authorization')));
    });

    test('rejects the request when the token cannot be obtained', () async {
      final adapter = _ScriptedAdapter([200]);
      final dio = Dio()
        ..httpClientAdapter = adapter
        ..interceptors.add(
          AuthTokenInterceptor(() => Future.error(StateError('no token'))),
        );
      await expectLater(
        dio.get<Object?>('https://api.example.com/x'),
        throwsA(isA<DioException>()),
      );
      expect(adapter.requests, isEmpty);
    });
  });

  group('DioClientFactory', () {
    test('applies bounded timeouts and never logs in release', () {
      final dio = DioClientFactory.create(
        baseUrl: 'https://api.example.com/',
        enableLogging: false,
      );
      expect(dio.options.connectTimeout, DioClientFactory.connectTimeout);
      expect(dio.options.receiveTimeout, DioClientFactory.receiveTimeout);
      expect(dio.interceptors.whereType<LogInterceptor>(), isEmpty);
      expect(dio.interceptors.whereType<RetryInterceptor>(), hasLength(1));
    });

    test('debug logging excludes headers and bodies', () {
      final dio = DioClientFactory.create(
        baseUrl: 'https://api.example.com/',
        enableLogging: true,
      );
      final log = dio.interceptors.whereType<LogInterceptor>().single;
      expect(log.requestHeader, isFalse);
      expect(log.responseHeader, isFalse);
      expect(log.requestBody, isFalse);
      expect(log.responseBody, isFalse);
    });
  });
}
