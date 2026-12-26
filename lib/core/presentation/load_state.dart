import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/result.dart';

enum LoadStatus { initial, loading, success, failure }

/// State of data loaded on demand, with refresh that keeps the current data
/// visible.
class LoadState<T> extends Equatable {
  const LoadState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.isRefreshing = false,
  });

  final LoadStatus status;
  final T? data;

  /// Set on failure. When [data] is also set, the refresh failed but older
  /// data is still shown (surface it as a snackbar, not a full error).
  final Failure? failure;
  final bool isRefreshing;

  bool get hasData => data != null;

  @override
  List<Object?> get props => [status, data, failure, isRefreshing];
}

/// Loads a value once and supports pull-to-refresh. Data kept from the last
/// visit is shown at once, while the new data loads.
abstract class LoadCubit<T> extends Cubit<LoadState<T>> {
  LoadCubit() : super(LoadState<T>());

  /// Data kept on the phone from the last visit, if there is any.
  T? get saved => null;

  Future<Result<T>> fetch({required bool forceRefresh});

  /// Loads unless data is already present (call from `initState`/`create`).
  Future<void> ensureLoaded() async {
    if (state.hasData || state.status == LoadStatus.loading) return;
    await _load(forceRefresh: false);
  }

  /// Loads again only when the data has become old. For when the app comes
  /// back to the front.
  Future<void> revalidate() async {
    if (!state.hasData) return;
    await _load(forceRefresh: false);
  }

  Future<void> refresh() => _load(forceRefresh: true);

  Future<void> retry() => _load(forceRefresh: true);

  Future<void> _load({required bool forceRefresh}) async {
    if (state.isRefreshing) return;
    final previous = state.data ?? saved;
    emit(
      LoadState(
        status: previous == null ? LoadStatus.loading : LoadStatus.success,
        data: previous,
        isRefreshing: previous != null,
      ),
    );
    Result<T> result;
    try {
      result = await fetch(forceRefresh: forceRefresh);
    } on Object {
      // Repositories return Results, but never leave the UI stuck in
      // `loading` if one throws anyway.
      result = Err(const UnknownFailure());
    }
    if (isClosed) return;
    emit(switch (result) {
      Success(:final value) => LoadState(
        status: LoadStatus.success,
        data: value,
      ),
      Err(:final failure) => LoadState(
        status: previous == null ? LoadStatus.failure : LoadStatus.success,
        data: previous,
        failure: failure,
      ),
    });
  }
}
