import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/failure_mapper.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/storage/cached_fetch.dart';
import 'package:grocery_app/core/storage/json_store.dart';
import 'package:grocery_app/features/catalog/data/api/catalog_api.dart';
import 'package:grocery_app/features/catalog/data/dtos/catalog_response_dto.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';
import 'package:grocery_app/features/catalog/domain/repositories/catalog_repository.dart';

/// The whole catalog, in memory and on the phone (see [CachedFetch]).
class CatalogRepositoryImpl implements CatalogRepository {
  CatalogRepositoryImpl({
    required CatalogApi api,
    required FailureMapper failureMapper,
    required JsonStore store,
    DateTime Function()? clock,
  }) : _api = api,
       _failureMapper = failureMapper {
    _cache = CachedFetch(
      fetch: _fetch,
      store: store,
      storageKey: storageKey,
      fromJson: (json) => CatalogResponseDto.fromJson(json).toEntity(),
      toJson: (catalog) => CatalogResponseDto.fromEntity(catalog).toJson(),
      clock: clock,
    );
  }

  static const storageKey = 'catalog.v1';

  final CatalogApi _api;
  final FailureMapper _failureMapper;
  late final CachedFetch<Catalog> _cache;

  @override
  Catalog? get saved => _cache.saved;

  @override
  Future<Result<Catalog>> getCatalog({bool forceRefresh = false}) =>
      _cache.get(forceRefresh: forceRefresh);

  // Conversion runs inside guard too, so an unexpected payload becomes a
  // Failure instead of an exception escaping to the cubit.
  Future<Result<Catalog>> _fetch() => _failureMapper.guard(() async {
    final response = await _api.getCatalog();
    if (response.isEmpty) throw const ServerFailure();
    return response.first.toEntity();
  }, reason: 'catalog fetch');
}
