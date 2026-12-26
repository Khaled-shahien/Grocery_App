import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';

abstract interface class CatalogRepository {
  /// The catalog of the last visit, kept on the phone. Null before the first
  /// successful load.
  Catalog? get saved;

  /// Returns the catalog in memory when it is fresh, otherwise fetches it.
  /// Concurrent callers share one in-flight request.
  Future<Result<Catalog>> getCatalog({bool forceRefresh = false});
}
