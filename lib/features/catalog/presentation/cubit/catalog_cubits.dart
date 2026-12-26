import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/core/presentation/load_state.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';
import 'package:grocery_app/features/catalog/domain/product_query.dart';
import 'package:grocery_app/features/catalog/domain/repositories/catalog_repository.dart';

/// App-wide catalog (categories, category lists, search, details).
class CatalogCubit extends LoadCubit<Catalog> {
  CatalogCubit(this._repository);

  final CatalogRepository _repository;

  @override
  Catalog? get saved => _repository.saved;

  @override
  Future<Result<Catalog>> fetch({required bool forceRefresh}) =>
      _repository.getCatalog(forceRefresh: forceRefresh);
}

class ProductQueryState extends Equatable {
  const ProductQueryState({
    this.query = '',
    this.sort = ProductSort.relevance,
    this.categoryId,
  });

  final String query;
  final ProductSort sort;

  /// Optional category filter (search screen chips).
  final String? categoryId;

  ProductQueryState copyWith({
    String? query,
    ProductSort? sort,
    String? Function()? categoryId,
  }) {
    return ProductQueryState(
      query: query ?? this.query,
      sort: sort ?? this.sort,
      categoryId: categoryId != null ? categoryId() : this.categoryId,
    );
  }

  @override
  List<Object?> get props => [query, sort, categoryId];
}

/// Search text (debounced), sort and filter for a product list screen.
class ProductQueryCubit extends Cubit<ProductQueryState> {
  ProductQueryCubit({
    AnalyticsService? analytics,
    String? categoryId,
    this.debounce = const Duration(milliseconds: 300),
  }) : _analytics = analytics,
       super(ProductQueryState(categoryId: categoryId));

  final AnalyticsService? _analytics;
  final Duration debounce;
  Timer? _debounceTimer;

  /// Applies [query] after the user pauses typing for [debounce].
  void setQuery(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounce, () => _applyQuery(query));
  }

  void clearQuery() {
    _debounceTimer?.cancel();
    emit(state.copyWith(query: ''));
  }

  void _applyQuery(String query) {
    if (isClosed) return;
    final trimmed = query.trim();
    if (trimmed == state.query) return;
    emit(state.copyWith(query: trimmed));
    if (trimmed.length >= 2) unawaited(_analytics?.logSearch(trimmed));
  }

  void setSort(ProductSort sort) => emit(state.copyWith(sort: sort));

  void setCategory(String? categoryId) =>
      emit(state.copyWith(categoryId: () => categoryId));

  @override
  Future<void> close() {
    _debounceTimer?.cancel();
    return super.close();
  }
}
