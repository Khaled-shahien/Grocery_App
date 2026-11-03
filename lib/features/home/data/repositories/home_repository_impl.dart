import 'package:grocery_app/core/error/failure_mapper.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/home/data/api/home_api.dart';
import 'package:grocery_app/features/home/domain/entities/home_feed.dart';
import 'package:grocery_app/features/home/domain/repositories/home_repository.dart';

/// Loads both home endpoints in parallel and caches the feed for [ttl].
class HomeRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl({
    required HomeApi api,
    required FailureMapper failureMapper,
    this.ttl = const Duration(minutes: 10),
    DateTime Function()? clock,
  }) : _api = api,
       _failureMapper = failureMapper,
       _clock = clock ?? DateTime.now;

  final HomeApi _api;
  final FailureMapper _failureMapper;
  final Duration ttl;
  final DateTime Function() _clock;

  HomeFeed? _cached;
  DateTime? _cachedAt;
  Future<Result<HomeFeed>>? _inFlight;

  @override
  Future<Result<HomeFeed>> getFeed({bool forceRefresh = false}) {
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

  Future<Result<HomeFeed>> _fetch() async {
    final result = await _failureMapper.guard(() async {
      final (recommended, deals) = await (
        _api.getRecommended(),
        _api.getTrendingDeals(),
      ).wait;
      return HomeFeed(
        recommended: recommended.firstOrNull?.items ?? const [],
        deals: deals.firstOrNull?.deals ?? const [],
      );
    }, reason: 'home feed fetch');

    switch (result) {
      case Success(:final value):
        _cached = value;
        _cachedAt = _clock();
        return result;
      case Err():
        final stale = _cached;
        return stale != null ? Success(stale) : result;
    }
  }
}
