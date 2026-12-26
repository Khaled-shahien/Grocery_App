import 'package:equatable/equatable.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';

/// Category keys as returned by the catalog API, in display order.
abstract final class CategoryIds {
  static const fruits = 'fruits';
  static const vegetables = 'vegetables';
  static const mushroom = 'mushroom';
  static const dairy = 'dairy';
  static const oats = 'oats';
  static const bread = 'bread';
  static const rice = 'rice';
  static const egg = 'egg';

  static const displayOrder = [
    fruits,
    vegetables,
    mushroom,
    dairy,
    oats,
    bread,
    rice,
    egg,
  ];
}

/// Known categories first (in [CategoryIds.displayOrder]), then any new keys
/// the backend adds, alphabetically. An unknown category ('') goes last.
int compareCategoryIds(String a, String b) {
  final ia = CategoryIds.displayOrder.indexOf(a);
  final ib = CategoryIds.displayOrder.indexOf(b);
  if (ia != -1 && ib != -1) return ia.compareTo(ib);
  if (ia != -1) return -1;
  if (ib != -1) return 1;
  if (a.isEmpty != b.isEmpty) return a.isEmpty ? 1 : -1;
  return a.compareTo(b);
}

class Category extends Equatable {
  const Category({required this.id, required this.productCount});

  final String id;
  final int productCount;

  @override
  List<Object?> get props => [id, productCount];
}

/// The whole product catalog, grouped by category.
class Catalog extends Equatable {
  Catalog({required Map<String, List<Product>> productsByCategory})
    : productsByCategory = Map.unmodifiable({
        for (final entry in productsByCategory.entries)
          entry.key: List<Product>.unmodifiable(entry.value),
      });

  final Map<String, List<Product>> productsByCategory;

  /// See [compareCategoryIds] for the order.
  List<Category> get categories {
    final keys = productsByCategory.keys.toList()..sort(compareCategoryIds);
    return [
      for (final key in keys)
        Category(id: key, productCount: productsByCategory[key]!.length),
    ];
  }

  List<Product> get allProducts => [
    for (final category in categories) ...productsByCategory[category.id]!,
  ];

  List<Product> productsIn(String categoryId) =>
      productsByCategory[categoryId] ?? const [];

  Product? productById(String id) {
    for (final products in productsByCategory.values) {
      for (final product in products) {
        if (product.id == id) return product;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [productsByCategory];
}
