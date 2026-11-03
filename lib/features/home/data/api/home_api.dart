import 'package:dio/dio.dart';
import 'package:grocery_app/features/home/data/dtos/home_dtos.dart';
import 'package:retrofit/retrofit.dart';

part 'home_api.g.dart';

/// Home feed endpoints. The base URL comes from the injected [Dio]
/// (`HOME_API_BASE_URL`, see config/README.md).
@RestApi()
abstract class HomeApi {
  factory HomeApi(Dio dio) = _HomeApi;

  @GET('recommended')
  Future<List<RecommendedResponseDto>> getRecommended();

  @GET('trendingDeals')
  Future<List<TrendingDealsResponseDto>> getTrendingDeals();
}
