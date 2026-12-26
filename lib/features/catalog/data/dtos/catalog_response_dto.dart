import 'package:grocery_app/features/catalog/data/dtos/product_dto.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';

/// `GET /products` returns `[{"categories": {"fruits": [...], ...}}]`.
class CatalogResponseDto {
  const CatalogResponseDto({required this.categories, this.skippedItems = 0});

  factory CatalogResponseDto.fromJson(Map<String, dynamic> json) {
    final raw = json['categories'];
    if (raw is! Map) throw const FormatException('Missing "categories" map');

    var skipped = 0;
    final categories = <String, List<ProductDto>>{};
    for (final MapEntry(:key, :value) in raw.entries) {
      if (key is! String || value is! List) {
        skipped++;
        continue;
      }
      final products = <ProductDto>[];
      final seenIds = <String>{};
      for (final item in value) {
        final dto = item is Map<String, Object?>
            ? ProductDto.tryParse(item)
            : null;
        if (dto == null || !seenIds.add(dto.id)) {
          skipped++;
          continue;
        }
        products.add(dto);
      }
      categories[key.toLowerCase()] = products;
    }
    return CatalogResponseDto(categories: categories, skippedItems: skipped);
  }

  factory CatalogResponseDto.fromEntity(Catalog catalog) => CatalogResponseDto(
    categories: {
      for (final MapEntry(:key, :value) in catalog.productsByCategory.entries)
        key: [for (final product in value) ProductDto.fromEntity(product)],
    },
  );

  final Map<String, List<ProductDto>> categories;

  /// Items dropped because they were malformed or duplicated.
  final int skippedItems;

  /// The same shape as the API sends, for the copy on the phone.
  Map<String, Object?> toJson() => {
    'categories': {
      for (final MapEntry(:key, :value) in categories.entries)
        key: [for (final dto in value) dto.toJson()],
    },
  };

  Catalog toEntity() => Catalog(
    productsByCategory: {
      for (final MapEntry(:key, :value) in categories.entries)
        key: [for (final dto in value) dto.toEntity(categoryId: key)],
    },
  );
}
