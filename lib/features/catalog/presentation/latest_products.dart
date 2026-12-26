import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';
import 'package:grocery_app/features/catalog/presentation/cubit/catalog_cubits.dart';
import 'package:grocery_app/features/home/presentation/cubit/home_cubit.dart';

/// Products as the catalog and the deals have them now, by id.
///
/// The cart and the favorites keep a copy of a product from the day it was
/// added; pages use this to show today's price, picture and name instead.
Map<String, Product> watchLatestProducts(BuildContext context) {
  final deals = context.select((HomeCubit cubit) => cubit.state.data?.deals);
  final catalog = context.select((CatalogCubit cubit) => cubit.state.data);
  return {
    for (final product in deals ?? const <Product>[]) product.id: product,
    for (final product in catalog?.allProducts ?? const <Product>[])
      product.id: product,
  };
}
