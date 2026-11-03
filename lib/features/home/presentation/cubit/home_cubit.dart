import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/presentation/load_state.dart';
import 'package:grocery_app/features/home/domain/entities/home_feed.dart';
import 'package:grocery_app/features/home/domain/repositories/home_repository.dart';

/// Home feed (recommended + trending deals), shared by the home tab and
/// the "trending deals" screen so opening it doesn't refetch (audit C26).
class HomeCubit extends LoadCubit<HomeFeed> {
  HomeCubit(this._repository);

  final HomeRepository _repository;

  @override
  Future<Result<HomeFeed>> fetch({required bool forceRefresh}) =>
      _repository.getFeed(forceRefresh: forceRefresh);
}
