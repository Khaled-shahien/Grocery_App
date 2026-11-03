import 'package:equatable/equatable.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';

/// An editorial tile on the home screen ("Recommended for you").
class RecommendedItem extends Equatable {
  const RecommendedItem({
    required this.id,
    required this.title,
    required this.imageUrl,
    this.description,
    this.categoryId,
  });

  final String id;
  final String title;
  final String? description;
  final String? categoryId;
  final String imageUrl;

  @override
  List<Object?> get props => [id, title, description, categoryId, imageUrl];
}

class HomeFeed extends Equatable {
  const HomeFeed({required this.recommended, required this.deals});

  final List<RecommendedItem> recommended;

  /// Trending deals are regular products (they can go to cart/favorites).
  final List<Product> deals;

  bool get isEmpty => recommended.isEmpty && deals.isEmpty;

  @override
  List<Object?> get props => [recommended, deals];
}
