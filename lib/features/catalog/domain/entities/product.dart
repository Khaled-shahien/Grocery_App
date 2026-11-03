import 'package:equatable/equatable.dart';
import 'package:grocery_app/core/money/money.dart';

/// A sellable item, regardless of which endpoint it came from.
class Product extends Equatable {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.imageUrl,
    this.nameEn,
    this.oldPrice,
    this.rating,
    this.unit,
    this.categoryId,
  });

  final String id;

  /// Arabic name as provided by the catalog.
  final String name;

  /// English name, when the backend provides one.
  final String? nameEn;
  final Money price;

  /// Pre-discount price; only meaningful when greater than [price].
  final Money? oldPrice;

  /// 0-5 stars, if rated.
  final double? rating;
  final String imageUrl;

  /// Selling unit, e.g. `kg`.
  final String? unit;
  final String? categoryId;

  String localizedName(String languageCode) =>
      languageCode == 'en' && (nameEn?.isNotEmpty ?? false) ? nameEn! : name;

  bool get hasDiscount => oldPrice != null && oldPrice! > price;

  /// Whole-number discount percentage, or 0 when not discounted.
  int get discountPercent {
    final old = oldPrice;
    if (old == null || !hasDiscount || old.minor == 0) return 0;
    return ((old.minor - price.minor) * 100 / old.minor).round();
  }

  @override
  List<Object?> get props => [
    id,
    name,
    nameEn,
    price,
    oldPrice,
    rating,
    imageUrl,
    unit,
    categoryId,
  ];
}
