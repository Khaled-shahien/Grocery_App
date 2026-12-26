import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/failure_mapper.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/storage/json_store.dart';
import 'package:grocery_app/features/catalog/data/api/catalog_api.dart';
import 'package:grocery_app/features/catalog/data/dtos/catalog_response_dto.dart';
import 'package:grocery_app/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';
import 'package:grocery_app/features/home/data/api/home_api.dart';
import 'package:grocery_app/features/home/data/dtos/home_dtos.dart';
import 'package:grocery_app/features/home/data/repositories/home_repository_impl.dart';
import 'package:grocery_app/features/home/domain/entities/home_feed.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/builders.dart';
import '../helpers/fakes.dart';

class _MockCatalogApi extends Mock implements CatalogApi {}

class _MockHomeApi extends Mock implements HomeApi {}

DioException _offline() => DioException(
  requestOptions: RequestOptions(path: '/'),
  type: DioExceptionType.connectionError,
);

void main() {
  late JsonStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await JsonStore.create();
  });

  final mapper = FailureMapper(RecordingCrashReporter());

  group('CatalogRepositoryImpl', () {
    late _MockCatalogApi api;
    late DateTime now;
    late CatalogRepositoryImpl repo;

    setUp(() {
      api = _MockCatalogApi();
      now = DateTime(2026);
      repo = CatalogRepositoryImpl(
        api: api,
        failureMapper: mapper,
        store: store,
        clock: () => now,
      );
    });

    final response = [CatalogResponseDto.fromJson(catalogJson.first)];

    test('fetches once and serves the cache within the TTL', () async {
      when(api.getCatalog).thenAnswer((_) async => response);
      final first = await repo.getCatalog();
      final second = await repo.getCatalog();
      expect(
        (first as Success<Catalog>).value.productsIn('fruits'),
        hasLength(2),
      );
      expect(second, isA<Success<Catalog>>());
      verify(api.getCatalog).called(1);
    });

    test('concurrent callers share one request', () async {
      final completer = Completer<List<CatalogResponseDto>>();
      when(api.getCatalog).thenAnswer((_) => completer.future);
      final a = repo.getCatalog();
      final b = repo.getCatalog();
      completer.complete(response);
      await Future.wait([a, b]);
      verify(api.getCatalog).called(1);
    });

    test('refetches after the TTL or when forced', () async {
      when(api.getCatalog).thenAnswer((_) async => response);
      await repo.getCatalog();
      now = now.add(const Duration(minutes: 11));
      await repo.getCatalog();
      await repo.getCatalog(forceRefresh: true);
      verify(api.getCatalog).called(3);
    });

    test('says that a refresh failed, and keeps the older data', () async {
      when(api.getCatalog).thenThrow(_offline());
      expect(
        (await repo.getCatalog() as Err<Catalog>).failure,
        const NetworkFailure(),
      );
      expect(repo.saved, isNull);

      when(api.getCatalog).thenAnswer((_) async => response);
      await repo.getCatalog();
      when(api.getCatalog).thenThrow(_offline());
      expect(
        (await repo.getCatalog(forceRefresh: true) as Err<Catalog>).failure,
        const NetworkFailure(),
      );
      expect(repo.saved?.productsIn('fruits'), hasLength(2));
    });

    test('the next start begins with what the last visit loaded', () async {
      when(api.getCatalog).thenAnswer((_) async => response);
      final loaded = (await repo.getCatalog() as Success<Catalog>).value;

      final next = CatalogRepositoryImpl(
        api: api,
        failureMapper: mapper,
        store: store,
        clock: () => now,
      );
      expect(next.saved, loaded);
      // Saved data is only a start: prices still have to be asked for.
      await next.getCatalog();
      verify(api.getCatalog).called(2);
    });

    test('a damaged copy on the phone counts as none', () async {
      for (final broken in <Object>[
        'text',
        {'categories': 5},
      ]) {
        await store.write(CatalogRepositoryImpl.storageKey, broken);
        expect(repo.saved, isNull);
      }
    });

    test(
      'an empty response is a server failure, not an endless spinner',
      () async {
        when(api.getCatalog).thenAnswer((_) async => []);
        expect(
          (await repo.getCatalog() as Err<Catalog>).failure,
          isA<ServerFailure>(),
        );
      },
    );
  });

  group('HomeRepositoryImpl', () {
    late _MockHomeApi api;
    late HomeRepositoryImpl repo;

    setUp(() {
      api = _MockHomeApi();
      repo = HomeRepositoryImpl(api: api, failureMapper: mapper, store: store);
    });

    test('reads the deals and drops doubles', () async {
      when(api.getTrendingDeals).thenAnswer(
        (_) async => [
          TrendingDealsResponseDto.fromJson(const {
            'trendingDeals': [
              {
                'id': 'd1',
                'name': 'طماطم',
                'nameEn': 'Tomatoes',
                'price': 12,
                'oldPrice': 15,
                'unit': 'kg',
                'category': 'vegetables',
                'imageUrl': 'https://a.com/t.jpg',
              },
              {
                'id': 'd1',
                'name': 'dup',
                'price': 1,
                'imageUrl': 'https://a.com/x.jpg',
              },
            ],
          }),
        ],
      );
      final feed = (await repo.getFeed() as Success<HomeFeed>).value;
      final deal = feed.deals.single;
      expect(deal.localizedName('en'), 'Tomatoes');
      expect(deal.unit, 'kg');
      expect(deal.categoryId, 'vegetables');
      expect(deal.discountPercent, 20);

      final next = HomeRepositoryImpl(
        api: api,
        failureMapper: mapper,
        store: store,
      );
      expect(next.saved, feed);
    });

    test('maps errors', () async {
      when(api.getTrendingDeals).thenThrow(_offline());
      expect(
        (await repo.getFeed() as Err<HomeFeed>).failure,
        const NetworkFailure(),
      );
    });
  });
}
