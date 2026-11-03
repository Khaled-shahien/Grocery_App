import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/api/api_service.dart';
import 'package:grocery_app/core/config/app_config.dart';
import 'package:grocery_app/core/config/firebase/firebase_options_for_flavor.dart';
import 'package:grocery_app/core/navigation/app_router.dart';
import 'package:grocery_app/core/network/dio_client_factory.dart';
import 'package:grocery_app/core/security/app_check.dart';
import 'package:grocery_app/core/services/shared_preferences_singleton.dart';
import 'package:grocery_app/core/widgets/custom_snackbar.dart';
import 'package:grocery_app/features/cart/cubit/cart/cart_cubit.dart';
import 'package:grocery_app/features/categories/cubit/products_cubit.dart';
import 'package:grocery_app/features/home/api_home/api_home.dart';
import 'package:grocery_app/features/home/cubit/home_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  await Firebase.initializeApp(options: firebaseOptionsFor(config.flavor));
  await activateAppCheck(FirebaseAppCheck.instance, config.flavor);
  await AppPrefs.init();

  final apiService = ApiService(
    DioClientFactory.create(baseUrl: config.productsApiBaseUrl),
  );
  AppRouter.apiService = apiService;
  final homeApiService = HomeApiService(
    DioClientFactory.create(baseUrl: config.homeApiBaseUrl),
  );

  runApp(GroceryApp(apiService: apiService, homeApiService: homeApiService));
}

class GroceryApp extends StatelessWidget {
  const GroceryApp({
    required this.apiService,
    required this.homeApiService,
    super.key,
  });

  final ApiService apiService;
  final HomeApiService homeApiService;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => CartCubit()),
        BlocProvider(create: (context) => ProductsCubit(apiService)),
        BlocProvider(
          create: (context) => HomeCubit(homeApiService)..fetchHomeData(),
        ),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: AppRouter.router,
        title: 'Grocery App',
        builder: (context, child) {
          return BlocListener<CartCubit, CartState>(
            listener: (context, state) {
              if (state is CartItemAdded || state is CartItemIncrease) {
                CustomSnackBar.showCart(
                  context: context,
                  title: 'Item Added',
                  message: 'Item successfully added to your cart',
                );
              }
              if (state is CartItemRemoved) {
                CustomSnackBar.showCart(
                  context: context,
                  title: 'Item Removed',
                  message: 'Item successfully removed from your cart',
                );
              }
            },
            child: child,
          );
        },
      ),
    );
  }
}
