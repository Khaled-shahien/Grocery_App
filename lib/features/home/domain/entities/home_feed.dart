import 'package:equatable/equatable.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';

/// What the home page adds to the catalog.
class HomeFeed extends Equatable {
  const HomeFeed({required this.deals});

  /// Deals are regular products (they can go to the cart and favorites).
  final List<Product> deals;

  @override
  List<Object?> get props => [deals];
}
