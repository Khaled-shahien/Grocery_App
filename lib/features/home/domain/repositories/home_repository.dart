import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/home/domain/entities/home_feed.dart';

abstract interface class HomeRepository {
  Future<Result<HomeFeed>> getFeed({bool forceRefresh = false});
}
