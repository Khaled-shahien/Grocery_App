import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/home/domain/entities/home_feed.dart';

abstract interface class HomeRepository {
  /// The feed of the last visit, kept on the phone. Null before the first
  /// successful load.
  HomeFeed? get saved;

  Future<Result<HomeFeed>> getFeed({bool forceRefresh = false});
}
