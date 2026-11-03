import 'package:grocery_app/features/catalog/domain/entities/product.dart';

enum ProductSort { relevance, priceLowHigh, priceHighLow, rating, discount }

/// Pure search/filter/sort over an in-memory product list.
///
/// The demo API has no server-side search or pagination (the whole catalog
/// is ~40 items in one response), so this runs on the client.
List<Product> queryProducts(
  List<Product> products, {
  String query = '',
  ProductSort sort = ProductSort.relevance,
  String? categoryId,
}) {
  final needle = _normalize(query);
  final filtered = products.where((p) {
    if (categoryId != null && p.categoryId != categoryId) return false;
    if (needle.isEmpty) return true;
    return _normalize(p.name).contains(needle) ||
        _normalize(p.nameEn ?? '').contains(needle);
  }).toList();

  int byRelevance(Product a, Product b) {
    if (needle.isEmpty) return 0;
    final aStarts = _startsWith(a, needle);
    final bStarts = _startsWith(b, needle);
    if (aStarts == bStarts) return 0;
    return aStarts ? -1 : 1;
  }

  final comparator = switch (sort) {
    ProductSort.relevance => byRelevance,
    ProductSort.priceLowHigh => (Product a, Product b) => a.price.compareTo(
      b.price,
    ),
    ProductSort.priceHighLow => (Product a, Product b) => b.price.compareTo(
      a.price,
    ),
    ProductSort.rating => (Product a, Product b) => (b.rating ?? 0).compareTo(
      a.rating ?? 0,
    ),
    ProductSort.discount =>
      (Product a, Product b) => b.discountPercent.compareTo(a.discountPercent),
  };
  return _stableSort(filtered, comparator);
}

bool _startsWith(Product p, String needle) =>
    _normalize(p.name).startsWith(needle) ||
    _normalize(p.nameEn ?? '').startsWith(needle);

/// Case-folds and unifies common Arabic letter variants so that, e.g.,
/// "احمر" matches "أحمر" and "برتقاله" matches "برتقالة".
String _normalize(String input) {
  return input
      .trim()
      .toLowerCase()
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp('[\u064B-\u065F\u0670]'), ''); // diacritics
}

List<T> _stableSort<T>(List<T> items, int Function(T a, T b) compare) {
  final indexed = items.indexed.toList()
    ..sort((a, b) {
      final result = compare(a.$2, b.$2);
      return result != 0 ? result : a.$1.compareTo(b.$1);
    });
  return [for (final (_, item) in indexed) item];
}
