import 'package:flutter/material.dart';
import 'package:grocery_app/features/cart/presentation/screens/cart_screen.dart';
import 'package:grocery_app/features/categories/presentation/screens/categories_screen.dart';
import 'package:grocery_app/features/favorites/presentation/screens/favorites_screen.dart';
import 'package:grocery_app/features/home/presentation/screens/home_screen.dart';
import 'package:grocery_app/features/profile/presentation/screens/profile_screen.dart';

class LayoutScreenBody extends StatefulWidget {
  const LayoutScreenBody({super.key});

  @override
  State<LayoutScreenBody> createState() => _LayoutScreenBodyState();
}

class _LayoutScreenBodyState extends State<LayoutScreenBody> {
  int _currentIndex = 2;

  final List<Widget> _screens = const [
    CategoriesScreen(),
    FavoritesScreen(),
    HomeScreen(),
    CartScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view),
            label: 'Categories',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            label: 'Favorites',
          ),
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            label: 'Cart',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
