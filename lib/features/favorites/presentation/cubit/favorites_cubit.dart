import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';
import 'package:grocery_app/features/favorites/domain/favorites_repository.dart';

enum FavoritesStatus { signedOut, loading, ready, failure }

class FavoritesState extends Equatable {
  const FavoritesState({
    required this.status,
    this.favorites = const [],
    this.failure,
    this.syncFailure,
    this.syncFailureCount = 0,
  });

  final FavoritesStatus status;
  final List<Product> favorites;
  final Failure? failure;
  final Failure? syncFailure;
  final int syncFailureCount;

  Set<String> get ids => {for (final product in favorites) product.id};

  bool contains(String productId) =>
      favorites.any((product) => product.id == productId);

  FavoritesState copyWith({
    FavoritesStatus? status,
    List<Product>? favorites,
    Failure? failure,
  }) {
    return FavoritesState(
      status: status ?? this.status,
      favorites: favorites ?? this.favorites,
      failure: failure,
      syncFailure: syncFailure,
      syncFailureCount: syncFailureCount,
    );
  }

  FavoritesState withSyncFailure(Failure failure) => FavoritesState(
    status: status,
    favorites: favorites,
    failure: this.failure,
    syncFailure: failure,
    syncFailureCount: syncFailureCount + 1,
  );

  @override
  List<Object?> get props => [
    status,
    favorites,
    failure,
    syncFailure,
    syncFailureCount,
  ];
}

/// The one source of truth for favorite state, so every heart icon in the
/// app stays consistent and the app no longer does one Firestore read per
/// product card (audit H-06).
class FavoritesCubit extends Cubit<FavoritesState> {
  FavoritesCubit({
    required FavoritesRepository repository,
    required SessionCubit session,
    required AnalyticsService analytics,
  }) : _repository = repository,
       _analytics = analytics,
       super(const FavoritesState(status: FavoritesStatus.signedOut)) {
    _onSession(session.state);
    _sessionSubscription = session.stream.listen(_onSession);
  }

  final FavoritesRepository _repository;
  final AnalyticsService _analytics;
  late final StreamSubscription<SessionState> _sessionSubscription;
  StreamSubscription<List<Product>>? _subscription;
  String? _uid;

  void _onSession(SessionState session) {
    final uid = session.uid;
    if (uid == _uid) return;
    _uid = uid;
    if (uid == null) {
      unawaited(_subscription?.cancel());
      _subscription = null;
      emit(const FavoritesState(status: FavoritesStatus.signedOut));
    } else {
      _subscribe(uid);
    }
  }

  void _subscribe(String uid) {
    unawaited(_subscription?.cancel());
    emit(const FavoritesState(status: FavoritesStatus.loading));
    _subscription = _repository
        .watchFavorites(uid)
        .listen(
          (favorites) => emit(
            state.copyWith(status: FavoritesStatus.ready, favorites: favorites),
          ),
          onError: (Object error) => emit(
            state.copyWith(
              status: FavoritesStatus.failure,
              failure: error is Failure ? error : const UnknownFailure(),
            ),
          ),
        );
  }

  void retry() {
    if (_uid case final uid?) _subscribe(uid);
  }

  /// Returns the new favorite state, or null when signed out.
  bool? toggle(Product product) {
    final uid = _uid;
    if (uid == null) return null;
    if (state.contains(product.id)) {
      remove(product.id);
      return false;
    }
    emit(state.copyWith(favorites: [product, ...state.favorites]));
    _write(_repository.add(uid, product));
    unawaited(_analytics.logAddToWishlist(productId: product.id));
    return true;
  }

  /// Removes and returns the product so the UI can offer "Undo".
  Product? remove(String productId) {
    final uid = _uid;
    if (uid == null) return null;
    final removed = state.favorites
        .where((product) => product.id == productId)
        .firstOrNull;
    if (removed == null) return null;
    emit(
      state.copyWith(
        favorites: [
          for (final product in state.favorites)
            if (product.id != productId) product,
        ],
      ),
    );
    _write(_repository.remove(uid, productId));
    return removed;
  }

  void restore(Product product) {
    final uid = _uid;
    if (uid == null || state.contains(product.id)) return;
    emit(state.copyWith(favorites: [product, ...state.favorites]));
    _write(_repository.add(uid, product));
  }

  void _write(Future<Result<void>> write) {
    // Results for a previous account (sign-out or switch while the write
    // was queued) must not surface in the next session.
    final uid = _uid;
    unawaited(
      write.then((result) {
        if (result case Err(:final failure) when !isClosed && _uid == uid) {
          emit(state.withSyncFailure(failure));
        }
      }),
    );
  }

  @override
  Future<void> close() async {
    await _sessionSubscription.cancel();
    await _subscription?.cancel();
    return super.close();
  }
}
