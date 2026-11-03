import 'package:dio/dio.dart';
import 'package:grocery_app/features/catalog/data/dtos/catalog_response_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'catalog_api.g.dart';

/// Catalog endpoints. The base URL comes from the injected [Dio]
/// (`PRODUCTS_API_BASE_URL`, see config/README.md).
@RestApi()
abstract class CatalogApi {
  factory CatalogApi(Dio dio) = _CatalogApi;

  @GET('products')
  Future<List<CatalogResponseDto>> getCatalog();
}
