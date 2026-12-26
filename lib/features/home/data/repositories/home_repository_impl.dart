import 'package:grocery_app/core/error/failure_mapper.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/storage/cached_fetch.dart';
import 'package:grocery_app/core/storage/json_store.dart';
import 'package:grocery_app/features/home/data/api/home_api.dart';
import 'package:grocery_app/features/home/data/dtos/home_dtos.dart';
import 'package:grocery_app/features/home/domain/entities/home_feed.dart';
import 'package:grocery_app/features/home/domain/repositories/home_repository.dart';

/// The deals on the home page, in memory and on the phone (see
/// [CachedFetch]).
class HomeRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl({
    required HomeApi api,
    required FailureMapper failureMapper,
    required JsonStore store,
    DateTime Function()? clock,
  }) : _api = api,
       _failureMapper = failureMapper {
    _cache = CachedFetch(
      fetch: _fetch,
      store: store,
      storageKey: storageKey,
      fromJson: (json) =>
          HomeFeed(deals: TrendingDealsResponseDto.fromJson(json).deals),
      toJson: (feed) => TrendingDealsResponseDto(feed.deals).toJson(),
      clock: clock,
    );
  }

  static const storageKey = 'home.v1';

  final HomeApi _api;
  final FailureMapper _failureMapper;
  late final CachedFetch<HomeFeed> _cache;

  @override
  HomeFeed? get saved => _cache.saved;

  @override
  Future<Result<HomeFeed>> getFeed({bool forceRefresh = false}) =>
      _cache.get(forceRefresh: forceRefresh);

  Future<Result<HomeFeed>> _fetch() => _failureMapper.guard(() async {
    final deals = await _api.getTrendingDeals();
    return HomeFeed(deals: deals.firstOrNull?.deals ?? const []);
  }, reason: 'home feed fetch');
}
