import 'package:grocery_app/features/catalog/data/dtos/json_readers.dart';
import 'package:grocery_app/features/catalog/data/dtos/product_dto.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';
import 'package:grocery_app/features/home/domain/entities/home_feed.dart';

/// `GET /recommended` returns `[{"recommended": [...]}]`.
class RecommendedResponseDto {
  const RecommendedResponseDto(this.items);

  factory RecommendedResponseDto.fromJson(Map<String, dynamic> json) {
    final raw = json['recommended'];
    if (raw is! List) throw const FormatException('Missing "recommended"');
    return RecommendedResponseDto([
      for (final item in raw)
        if (item is Map<String, Object?>) ?_parseItem(item),
    ]);
  }

  final List<RecommendedItem> items;

  static RecommendedItem? _parseItem(Map<String, Object?> json) {
    final id = JsonReaders.string(json['id']);
    final title = JsonReaders.string(json['title']);
    final imageUrl = JsonReaders.httpsUrl(json['imageUrl']);
    if (id == null || title == null || imageUrl == null) return null;
    return RecommendedItem(
      id: id,
      title: title,
      description: JsonReaders.string(json['description']),
      categoryId: JsonReaders.string(json['category'])?.toLowerCase(),
      imageUrl: imageUrl,
    );
  }
}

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
}
