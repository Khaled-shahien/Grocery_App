import 'package:equatable/equatable.dart';
import 'package:grocery_app/core/money/money.dart';
import 'package:grocery_app/features/catalog/data/dtos/json_readers.dart';
import 'package:grocery_app/features/catalog/data/english_names.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';

/// Wire format of a product (catalog API and the favorites documents).
///
/// Prices are decimal EGP on the wire and converted to [Money] once, here.
class ProductDto extends Equatable {
  const ProductDto({
    required this.id,
    required this.name,
    required this.price,
    required this.imageUrl,
    this.nameEn,
    this.oldPrice,
    this.rating,
    this.unit,
  });

  factory ProductDto.fromEntity(Product product) => ProductDto(
    id: product.id,
    name: product.name,
    nameEn: product.nameEn,
    price: product.price.major,
    oldPrice: product.oldPrice?.major,
    rating: product.rating,
    imageUrl: product.imageUrl,
    unit: product.unit,
  );

  final String id;
  final String name;
  final String? nameEn;
  final num price;
  final num? oldPrice;
  final num? rating;
  final String imageUrl;
  final String? unit;

  // Same bounds as firestore.rules, so anything parsed here can also be
  // saved to the cart and favorites.
  static const maxPrice = 1000000;
  static const maxIdLength = 128;
  static const maxNameLength = 200;
  static const maxUnitLength = 20;

  /// Returns null when a required field is missing or invalid.
  static ProductDto? tryParse(Map<String, Object?> json) {
    final id = JsonReaders.string(json['id']);
    final name = JsonReaders.string(json['name']);
    final price = JsonReaders.number(json['price']);
    final imageUrl = JsonReaders.httpsUrl(json['imageUrl']);
    if (id == null || name == null || imageUrl == null) return null;
    if (id.length > maxIdLength || name.length > maxNameLength) return null;
    if (price == null || !_isValidPrice(price)) return null;
    final rating = JsonReaders.number(json['rating']);
    final oldPrice = JsonReaders.number(json['oldPrice']);
    final nameEn =
        JsonReaders.string(json['nameEn']) ?? englishProductNames[name];
    final unit = JsonReaders.string(json['unit']);
    return ProductDto(
      id: id,
      name: name,
      nameEn: nameEn != null && nameEn.length <= maxNameLength ? nameEn : null,
      price: price,
      oldPrice: oldPrice != null && _isValidPrice(oldPrice) ? oldPrice : null,
      rating: rating != null && rating >= 0 && rating <= 5 ? rating : null,
      imageUrl: imageUrl,
      unit: unit != null && unit.length <= maxUnitLength ? unit : null,
    );
  }

  static bool _isValidPrice(num value) =>
      value.isFinite && value >= 0 && value <= maxPrice;

  Product toEntity({String? categoryId}) => Product(
    id: id,
    name: name,
    nameEn: nameEn,
    price: Money.fromMajor(price),
    oldPrice: oldPrice == null ? null : Money.fromMajor(oldPrice!),
    rating: rating?.toDouble(),
    imageUrl: imageUrl,
    unit: unit,
    categoryId: categoryId,
  );

  /// Matches the legacy favorites document shape (id, name, price,
  /// oldPrice, rating, imageUrl) plus the optional new fields.
  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (nameEn != null) 'nameEn': nameEn,
    'price': price,
    if (oldPrice != null) 'oldPrice': oldPrice,
    if (rating != null) 'rating': rating,
    'imageUrl': imageUrl,
    if (unit != null) 'unit': unit,
  };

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
  ];
}
