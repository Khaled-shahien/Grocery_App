import 'package:grocery_app/features/catalog/data/dtos/json_readers.dart';
import 'package:grocery_app/features/catalog/data/dtos/product_dto.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';

/// `GET /trendingDeals` returns `[{"trendingDeals": [...]}]`. Each deal has
/// the product fields plus `nameEn`, `unit`, `category`, `stock`.
class TrendingDealsResponseDto {
  const TrendingDealsResponseDto(this.deals);

  factory TrendingDealsResponseDto.fromJson(Map<String, dynamic> json) {
    final raw = json['trendingDeals'];
    if (raw is! List) throw const FormatException('Missing "trendingDeals"');
    final seen = <String>{};
    return TrendingDealsResponseDto([
      for (final item in raw)
        if (item is Map<String, Object?>)
          if (ProductDto.tryParse(item) case final dto?)
            if (seen.add(dto.id))
              dto.toEntity(
                categoryId: JsonReaders.string(item['category'])?.toLowerCase(),
              ),
    ]);
  }

  final List<Product> deals;

  /// The same shape as the API sends, for the copy on the phone.
  Map<String, Object?> toJson() => {
    'trendingDeals': [
      for (final deal in deals)
        {...ProductDto.fromEntity(deal).toJson(), 'category': ?deal.categoryId},
    ],
  };
}
