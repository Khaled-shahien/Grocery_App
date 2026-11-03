import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';

abstract interface class CatalogRepository {
  /// Returns the cached catalog when fresh, otherwise fetches it.
  /// Concurrent callers share one in-flight request.
  Future<Result<Catalog>> getCatalog({bool forceRefresh = false});
}
