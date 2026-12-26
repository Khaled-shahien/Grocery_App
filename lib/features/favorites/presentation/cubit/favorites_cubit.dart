import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';
import 'package:grocery_app/features/favorites/domain/favorites_repository.dart';

enum FavoritesStatus { loading, ready, failure }

class FavoritesState extends Equatable {
  const FavoritesState({
    required this.status,
    this.favorites = const [],
    this.failure,
    this.syncFailure,
    this.syncFailureCount = 0,
    this.waitingCount = 0,
  });

  final FavoritesStatus status;
  final List<Product> favorites;
  final Failure? failure;
  final Failure? syncFailure;
  final int syncFailureCount;

  /// Favorites from before signing in that could not be added yet.
  final int waitingCount;

  bool contains(String productId) =>
      favorites.any((product) => product.id == productId);

  /// [failure] belongs to [status]: it stays until there is a new status.
  FavoritesState copyWith({
    FavoritesStatus? status,
    List<Product>? favorites,
    Failure? failure,
    int? waitingCount,
  }) {
    return FavoritesState(
      status: status ?? this.status,
      favorites: favorites ?? this.favorites,
      failure: status == null ? this.failure : failure,
      syncFailure: syncFailure,
      syncFailureCount: syncFailureCount,
      waitingCount: waitingCount ?? this.waitingCount,
    );
  }

  FavoritesState withSyncFailure(Failure failure) => FavoritesState(
    status: status,
    favorites: favorites,
    failure: this.failure,
    syncFailure: failure,
    syncFailureCount: syncFailureCount + 1,
    waitingCount: waitingCount,
  );

  @override
  List<Object?> get props => [
    status,
    favorites,
    failure,
    syncFailure,
    syncFailureCount,
    waitingCount,
  ];
}

/// The one source of truth for favorite state, so every heart icon in the
/// app stays consistent and the app no longer does one Firestore read per
/// product card (audit H-06).
///
/// Kept on the phone for someone without an account, and synced with
/// Firestore for someone signed in.
class FavoritesCubit extends Cubit<FavoritesState> {
  FavoritesCubit({
    required FavoritesRepository repository,
    required GuestFavoritesStore phoneStore,
    required SessionCubit session,
    required AnalyticsService analytics,
  }) : _repository = repository,
       _phone = phoneStore,
       _analytics = analytics,
       super(const FavoritesState(status: FavoritesStatus.loading)) {
    _onSession(session.state);
    _sessionSubscription = session.stream.listen(_onSession);
  }

  final FavoritesRepository _repository;
  final GuestFavoritesStore _phone;
  final AnalyticsService _analytics;
  late final StreamSubscription<SessionState> _sessionSubscription;
  StreamSubscription<List<Product>>? _subscription;

  /// Null for a guest.
  String? _uid;
  bool _sessionKnown = false;

  /// Accounts with a move under way, see `CartCubit`.
  final _moving = <String>{};

  void _onSession(SessionState session) {
    if (session.status == SessionStatus.unknown) return;
    final uid = session.uid;
    if (_sessionKnown && uid == _uid) return;
    _sessionKnown = true;
    _uid = uid;
    unawaited(_subscription?.cancel());
    _subscription = null;
    if (uid == null) {
      emit(
        FavoritesState(status: FavoritesStatus.ready, favorites: _phone.read()),
      );
    } else {
      _subscribe(uid);
      unawaited(moveGuestFavorites());
    }
  }

  void _subscribe(String uid) {
    unawaited(_subscription?.cancel());
    emit(
      FavoritesState(
        status: FavoritesStatus.loading,
        syncFailureCount: state.syncFailureCount,
        waitingCount: state.waitingCount,
      ),
    );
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

  /// Like `CartCubit.moveGuestCart`: from here on for this account only, and
  /// on the phone until the server has it.
  Future<void> moveGuestFavorites() async {
    final uid = _uid;
    if (uid == null || !_moving.add(uid)) return;
    final guest = _phone.read();
    if (guest.isNotEmpty) {
      final ids = {for (final product in guest) product.id};
      unawaited(
        _phone.writeWaiting(uid, [
          ...guest,
          for (final product in _phone.readWaiting(uid))
            if (!ids.contains(product.id)) product,
        ]),
      );
      unawaited(_phone.write(const []));
    }
    final waiting = _phone.readWaiting(uid);
    if (waiting.isEmpty) {
      _moving.remove(uid);
      return;
    }
    final result = await _repository.addAll(uid, waiting);
    if (result.isSuccess) unawaited(_phone.writeWaiting(uid, const []));
    _moving.remove(uid);
    if (isClosed || _uid != uid) return;
    switch (result) {
      case Success():
        emit(state.copyWith(waitingCount: 0));
      case Err(:final failure):
        emit(state.copyWith(waitingCount: waiting.length));
        if (failure is! NetworkFailure) emit(state.withSyncFailure(failure));
    }
  }

  void retry() {
    if (_uid case final uid?) {
      _subscribe(uid);
      unawaited(moveGuestFavorites());
    }
  }

  /// Does nothing while the favorites are not loaded or have the product.
  void add(Product product) {
    if (state.status != FavoritesStatus.ready || state.contains(product.id)) {
      return;
    }
    _put(product);
    unawaited(_analytics.logAddToWishlist(productId: product.id));
  }

  /// Returns what "Undo" should do, or null when there was nothing to remove.
  void Function()? remove(String productId) {
    final removed = state.favorites
        .where((product) => product.id == productId)
        .firstOrNull;
    if (removed == null) return null;
    final uid = _uid;
    emit(
      state.copyWith(
        favorites: [
          for (final product in state.favorites)
            if (product.id != productId) product,
        ],
      ),
    );
    if (uid == null) {
      unawaited(_phone.write(state.favorites));
    } else {
      _write(_repository.remove(uid, productId));
    }
    return () {
      // The notice can outlive the session: never into someone else's list.
      if (isClosed || _uid != uid || state.contains(productId)) return;
      _put(removed);
    };
  }

  void _put(Product product) {
    emit(state.copyWith(favorites: [product, ...state.favorites]));
    if (_uid case final uid?) {
      _write(_repository.add(uid, product));
    } else {
      unawaited(_phone.write(state.favorites));
    }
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
  Future<void> close() {
    unawaited(_sessionSubscription.cancel());
    unawaited(_subscription?.cancel());
    return super.close();
  }
}
