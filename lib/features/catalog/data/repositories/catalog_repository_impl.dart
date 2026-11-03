import 'dart:async';

import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/failure_mapper.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/catalog/data/api/catalog_api.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';
import 'package:grocery_app/features/catalog/domain/repositories/catalog_repository.dart';

/// Fetches the catalog and keeps it in memory for [ttl].
///
/// Concurrent callers share a single in-flight request, so opening several
/// catalog screens at once costs one network call (audit M-04). When a
/// refresh fails but an older copy exists, the older copy is served.
class CatalogRepositoryImpl implements CatalogRepository {
  CatalogRepositoryImpl({
    required CatalogApi api,
    required FailureMapper failureMapper,
    this.ttl = const Duration(minutes: 10),
    DateTime Function()? clock,
  }) : _api = api,
       _failureMapper = failureMapper,
       _clock = clock ?? DateTime.now;

  final CatalogApi _api;
  final FailureMapper _failureMapper;
  final Duration ttl;
  final DateTime Function() _clock;

  Catalog? _cached;
  DateTime? _cachedAt;
  Future<Result<Catalog>>? _inFlight;

  @override
  Future<Result<Catalog>> getCatalog({bool forceRefresh = false}) {
    final cached = _cached;
    final cachedAt = _cachedAt;
    if (!forceRefresh &&
        cached != null &&
        cachedAt != null &&
        _clock().difference(cachedAt) < ttl) {
      return Future.value(Success(cached));
    }
    return _inFlight ??= _fetch().whenComplete(() => _inFlight = null);
  }

  Future<Result<Catalog>> _fetch() async {
    // Conversion runs inside guard too, so an unexpected payload becomes a
    // Failure instead of an exception escaping to the cubit.
    final result = await _failureMapper.guard(() async {
      final response = await _api.getCatalog();
      return response.isEmpty ? null : response.first.toEntity();
    }, reason: 'catalog fetch');
    switch (result) {
      case Success(value: final catalog?):
        _cached = catalog;
        _cachedAt = _clock();
        return Success(catalog);
      case Success():
        return _staleOr(const ServerFailure());
      case Err(:final failure):
        return _staleOr(failure);
    }
  }

  Result<Catalog> _staleOr(Failure failure) {
    final stale = _cached;
    return stale != null ? Success(stale) : Err(failure);
  }
}
